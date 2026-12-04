import AppKit
import Metal
import SwiftUI

/// Static native Metal port of the user's Shaders Studio Art v4 material.
/// Original: shaders-studio/src/render/art.ts (b7299ff3fcb25dc0f7f680cca904f81ddc7447b5).
/// Original five-pigment presets: src/editor/model.ts (cec8052dadb79aa4db00e6c6d72247ea28d31be3).
/// Phase is fixed and motion disabled; no timer or WebView is retained.
@MainActor
enum LunaHomeArt {
    private struct Renderer {
        let device: MTLDevice
        let queue: MTLCommandQueue
        let pipeline: MTLComputePipelineState
    }

    private static let renderer: Renderer? = {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        do {
            let library = try device.makeLibrary(source: shader, options: nil)
            guard let function = library.makeFunction(name: "lunaPaint") else { return nil }
            return Renderer(device: device, queue: queue, pipeline: try device.makeComputePipelineState(function: function))
        } catch {
            NSLog("Luna artwork shader: %@", String(describing: error))
            return nil
        }
    }()

    private struct Key: Hashable { let theme: HomeTheme; let width: Int; let height: Int }
    private static var cache: [Key: NSImage] = [:]
    private static var order: [Key] = []

    static func image(_ theme: HomeTheme, size: CGSize, scale: CGFloat) -> NSImage? {
        guard size.width > 0, size.height > 0, let renderer, let pigments = palette(theme) else { return nil }
        // Bound memory/compute, and keep thumbnails at their actual pixel size.
        let pixelScale = min(scale, 1280 / max(size.width, size.height))
        let w = max(1, Int((size.width * pixelScale).rounded()))
        let h = max(1, Int((size.height * pixelScale).rounded()))
        let key = Key(theme: theme, width: w, height: h)
        if let cached = cache[key] { return cached }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: false)
        descriptor.usage = .shaderWrite
        descriptor.storageMode = .shared
        guard let texture = renderer.device.makeTexture(descriptor: descriptor),
              let command = renderer.queue.makeCommandBuffer(), let encoder = command.makeComputeCommandEncoder() else { return nil }
        var parameters = pigments.map { hex in
            SIMD4<Swift.Float>(Swift.Float((hex >> 16) & 255) / 255, Swift.Float((hex >> 8) & 255) / 255, Swift.Float(hex & 255) / 255, 0)
        }
        parameters.append(SIMD4<Swift.Float>(style(theme), 0, 0, 0))
        encoder.setComputePipelineState(renderer.pipeline)
        encoder.setTexture(texture, index: 0)
        parameters.withUnsafeBytes { buffer in
            if let address = buffer.baseAddress { encoder.setBytes(address, length: buffer.count, index: 0) }
        }
        let tw = renderer.pipeline.threadExecutionWidth
        let th = max(1, renderer.pipeline.maxTotalThreadsPerThreadgroup / tw)
        encoder.dispatchThreads(MTLSize(width: w, height: h, depth: 1), threadsPerThreadgroup: MTLSize(width: tw, height: th, depth: 1))
        encoder.endEncoding()
        command.commit()
        command.waitUntilCompleted()
        guard command.status == .completed else {
            NSLog("Luna artwork rendering: %@", String(describing: command.error))
            return nil
        }
        var bytes = Data(count: w * h * 4)
        bytes.withUnsafeMutableBytes { buffer in
            if let address = buffer.baseAddress {
                texture.getBytes(address, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
            }
        }
        guard let provider = CGDataProvider(data: bytes as CFData),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let cg = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32,
                               bytesPerRow: w * 4, space: colorSpace,
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                               provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        let image = NSImage(cgImage: cg, size: size)
        if order.count >= 12 { cache[order.removeFirst()] = nil }
        order.append(key)
        cache[key] = image
        return image
    }

    private static func palette(_ theme: HomeTheme) -> [UInt32]? {
        switch theme {
        case .artDaylight: return [0x343816, 0x9acfe3, 0xf0d6ca, 0xce942c, 0xbecb42]
        case .artSunrise: return [0x37483e, 0xa9c5d5, 0xf0c9ab, 0xdc9752, 0xac9d59]
        case .artSunset: return [0x302e38, 0xc76d58, 0xe7a979, 0xcf742e, 0x716443]
        case .artGoldenHour: return [0x383921, 0xd6bd83, 0xf0ddba, 0xc58a2d, 0x8a9846]
        case .artNight: return [0x10191e, 0x263b43, 0x53636a, 0x9d9c80, 0x394d49]
        case .artBlueNight: return [0x101b32, 0x264b77, 0x6787aa, 0xa2bbca, 0x354d6c]
        case .artPurpleNight: return [0x23182f, 0x51406f, 0x847493, 0xc9a6b2, 0x42364f]
        case .artMist: return [0x43564f, 0xa7bec3, 0xe1ded0, 0xb8a67f, 0x869b83]
        default: return nil
        }
    }

    private static func style(_ theme: HomeTheme) -> Swift.Float {
        switch theme {
        case .artSunrise, .artPurpleNight, .artMist: return 1
        case .artSunset, .artBlueNight: return 2
        default: return 0
        }
    }

    private static let shader = #"""
#include <metal_stdlib>
using namespace metal;

float paintHash(float2 p) {
 float3 q = fract(float3(p.x,p.y,p.x)*float3(.1031,.1030,.0973));
 q = q+float3(dot(q,q.yzx+float3(33.33)));
 return fract((q.x+q.y)*q.z);
}
// Value and analytic spatial gradient: fixed support-space relief at all resolutions.
float3 paintNoise(float2 p) {
 float2 i = floor(p);
 float2 f = fract(p);
 float2 u = f*f*(float2(3.0)-2.0*f);
 float2 du = 6.0*f*(float2(1.0)-f);
 float a = paintHash(i);
 float b = paintHash(i+float2(1.0,0.0));
 float c = paintHash(i+float2(0.0,1.0));
 float d = paintHash(i+float2(1.0,1.0));
 float k = a-b-c+d;
 return float3(a+(b-a)*u.x+(c-a)*u.y+k*u.x*u.y,du.x*(b-a+k*u.y),du.y*(c-a+k*u.x));
}
float pigmentNoise(float2 p) {
 return paintNoise(p).x;
}
float pigmentFractal(float2 p) {
 return .57*pigmentNoise(p)+.28*pigmentNoise(p*2.13+float2(5.3,8.1))+.15*pigmentNoise(p*4.37+float2(9.4,2.6));
}
float2 paintAxes(float2 p,float angle) {
 return float2(dot(p,float2(cos(angle),sin(angle))),dot(p,float2(-sin(angle),cos(angle))));
}
// A broad irregular brush load ends in sparse contacts with the tooth of the support.
// The actual underlying color shows through; no white grit is painted across the scene.
float paintCoverage(float distance,float pressure,float tooth,float oil,float aa) {
 float dryWidth = mix(.009,.039,oil);
 float body = distance+(pressure-.5)*dryWidth;
 float abrasion = smoothstep(.03,.92,tooth);
 float contact = body-(abrasion-.5)*dryWidth*1.05;
 return smoothstep(-aa,aa,contact);
}
// Finite irregular swaths, not a repeating stamp lattice. The stretched density is
// continuous along the bristles; each swath ends at a different longitudinal position.
float paintSwath(float2 p,float2 center,float2 extent,float angle,float seed,float tooth,float oil,float aa) {
 float2 q = paintAxes(p-center,angle);
 float2 v = q/extent;
 float rough = pigmentNoise(q*float2(7.0,45.0)+float2(seed,3.1));
 float ends = pigmentNoise(q*float2(15.0,12.0)+float2(7.0,seed));
 float taper = 1.0-.48*pow(abs(v.x),2.0);
 float d = min((1.0-abs(v.x))*extent.x,(taper-abs(v.y))*extent.y);
 d = d+(rough-.5)*extent.y*.32+(ends-.5)*extent.y*.20;
 return paintCoverage(d,rough,tooth,oil,aa);
}
float3 paintLayer(float3 ground,float3 pigment,float cover,float load) {
 return mix(ground,pigment,clamp(cover*load,0.0,1.0));
}
float3 artMaterial(float2 uv,float2 res,float3 dark,float3 air,float3 paper,float3 accent,float3 under,float phase,float style,float oil,float sketch,float4 motion) {
 float aspect = res.x/min(res.x,res.y);
 float aa = .8/min(res.x,res.y);
 float2 p = (uv-float2(.5))*res/min(res.x,res.y);
 float x = uv.x;
 float y = uv.y;
 float t = fmod(phase, 6.28318530718f);
 float amount = motion.x;
 float atmosphere = amount*motion.y;
 float driftStrength = amount*motion.z;
 float shimmer = amount*motion.w;
 // Periodic low-frequency displacement of individual pigment passes only.
 float wind = .10*sin(t)+.035*sin(2.0*t+.5)-.035*sin(.5);
 float breath = sin(t+.65)-sin(.65);
 // Grain is a field of compressed fibres and shallow pits, never time dependent.
 float3 ground = paintNoise(p*float2(310.0,407.0)+float2(4.2,9.6));
 float3 fleck = paintNoise(p*float2(147.0,213.0)+float2(8.1,1.4));
 float tooth = clamp(.60*ground.x+.40*fleck.x,0.0,1.0);
 float pressure = pigmentFractal(p*float2(10.0,23.0)+float2(7.3,2.0));
 float coarse = pigmentFractal(p*4.9+float2(2.1,8.4));
 float3 col = paper;
 float direction = -.13;
 float edge = 0.0;
 // Warm ground, then large opaque passes. Each pass has its own exposed edge.
 col = paintLayer(col,air,paintCoverage(.10,pressure,tooth,oil,aa),1.0);
 if(style<.5){
  // Low, asymmetric woodland and open field. Broad opaque planes, not a gradient landscape.
  float back = .43-.115*exp(-pow(abs(x-.73)*4.7,2.0))-.08*exp(-pow(abs(x-.14)*5.2,2.0))+.11*(pigmentFractal(float2(x*7.7,2.9))-.5);
  float front = .57-.15*exp(-pow(abs(x-.09)*3.8,2.0))-.067*exp(-pow(abs(x-.95)*5.4,2.0))+.10*(pigmentFractal(float2(x*10.0,9.1))-.5);
  float field = .64+.07*sin(x*4.2+.8)+.055*(pigmentFractal(float2(x*8.5,5.4))-.5);
  float sky = 1.0-paintCoverage(y-back,pressure,tooth,oil,aa);
  float lightPass = pigmentFractal(float2(p.x*3.6-wind*atmosphere*6.0,p.y*11.0+breath*.2*atmosphere));
  float lightMask = smoothstep(.42,.77,lightPass)*sky;
  col = paintLayer(col,mix(air,paper,.40),lightMask,atmosphere*.48);
  float s1 = paintSwath(p+float2(wind*driftStrength,breath*.008*driftStrength),float2(-.30*aspect,-.34),float2(.31*aspect,.027),-.18,2.0,tooth,oil,aa);
  float s2 = paintSwath(p+float2(-wind*.65*driftStrength,breath*.014*driftStrength),float2(.27*aspect,-.18),float2(.22*aspect,.038),-.28,5.0,tooth,oil,aa);
  col = paintLayer(col,mix(accent,paper,.33),max(s1,s2)*sky,.87);
  float far = paintCoverage(y-back,pressure,tooth,oil,aa);
  float near = paintCoverage(y-front,pressure,tooth,oil,aa);
  col = paintLayer(col,mix(dark,under,.56),far,1.0);
  col = paintLayer(col,dark,near,1.0);
  float hillside = paintSwath(p+float2(wind*.18*atmosphere,0.0),float2(.29*aspect,.025),float2(.25*aspect,.064),-.29,11.0,tooth,oil,aa);
  col = paintLayer(col,mix(dark,under,.35),hillside*near,.89);
  float meadow = paintCoverage(y-field,pressure,tooth,oil,aa);
  col = paintLayer(col,paper,meadow,1.0);
  float ochre = paintSwath(p,float2(-.18*aspect,.23),float2(.60*aspect,.071),-.035,13.0,tooth,oil,aa);
  float green = paintSwath(p+float2(wind*.30*shimmer,breath*.015*shimmer),float2(.17*aspect,.16),float2(.42*aspect,.047),.06,16.0,tooth,oil,aa);
  float foreground = paintSwath(p,float2(-.28*aspect,.45),float2(.31*aspect,.033),.04,19.0,tooth,oil,aa);
  col = paintLayer(col,accent,ochre*meadow,.98);
  col = paintLayer(col,under,green*meadow,1.0);
  col = paintLayer(col,mix(accent,paper,.48),foreground*meadow,.85);
  float fieldEdge = 1.0-smoothstep(.002,.032,abs(y-field));
  edge = max(fieldEdge,1.0-smoothstep(.002,.035,abs(y-front)));
  direction = mix(-.13,.23,near*(1.0-meadow));
 }else if(style<1.5){
  // An original sky study: long dry scumbles surrounding a bank of broken opaque cloud.
  float drift = wind*driftStrength;
  float cloudBreath = breath*.027*driftStrength;
  float2 cloudP = p+float2(drift,0.0);
  col = paintLayer(col,mix(air,dark,.38),paintSwath(p,float2(.09*aspect,-.35),float2(.75*aspect,.16),-.045,3.0,tooth,oil,aa),.84);
  float bankA = .135-length(float2((x-.25+drift)*.56,(y-.40+cloudBreath)*1.15));
  float bankB = .155-length(float2((x-.43+drift)*.62,(y-.32-cloudBreath*.7)*1.04));
  float bankC = .11-length(float2((x-.60+drift)*.57,(y-.40+cloudBreath*.5)*1.18));
  float bank = max(max(bankA,bankB),bankC)+.10*(coarse-.5);
  float glaze = pigmentFractal(float2(p.x*4.0-wind*atmosphere*5.0,p.y*10.0));
  col = paintLayer(col,mix(air,paper,.35),smoothstep(.42,.76,glaze),atmosphere*.45);
  float cloudA = paintCoverage(bank,pressure,tooth,oil,aa);
  float cloudB = paintCoverage(bank-.024+.055*(.48-y)+.065*(pressure-.5),pressure,tooth,oil,aa);
  float cloudC = paintSwath(cloudP,float2(.34*aspect,.23),float2(.33*aspect,.057),-.10,15.0,tooth,oil,aa);
  col = paintLayer(col,mix(air,dark,.26),max(cloudA,cloudB),.95);
  col = paintLayer(col,mix(paper,accent,.13),max(cloudB,cloudC),1.0);
  float upper = paintCoverage(bank-.055+.20*(.40-y),pressure,tooth,oil,aa)*cloudA;
  col = paintLayer(col,paper,upper,1.0);
  float light = paintSwath(cloudP,float2(.01*aspect,-.16),float2(.22*aspect,.035),-.16,23.0,tooth,oil,aa)*cloudA;
  col = paintLayer(col,paper,light,1.0);
  float low = paintSwath(cloudP,float2(-.12*aspect,.32),float2(.44*aspect,.042),.02,26.0,tooth,oil,aa);
  col = paintLayer(col,mix(under,air,.52),low,.8);
  edge = max(max(cloudA*(1.0-upper),cloudC),low)*.5;
  direction = -.19;
 }else{
  // Coast: blue horizon, dark headland and a pale sweep of sand with broken wave marks.
  float shore = .63+.28*(x-.5)+.065*sin(x*4.4)+.055*(coarse-.5);
  float headland = min(.31-x+.07*(coarse-.5),y-.30-.23*x);
  float sea = paintCoverage(y-.36,pressure,tooth,oil,aa);
  col = paintLayer(col,mix(dark,air,.64),sea,1.0);
  float water = paintSwath(p+float2(wind*.7*shimmer,breath*.035*shimmer),float2(.18*aspect,.075),float2(.52*aspect,.082),-.06,3.0,tooth,oil,aa);
  col = paintLayer(col,air,water*sea,.90);
  float cliff = paintCoverage(headland,pressure,tooth,oil,aa);
  col = paintLayer(col,dark,cliff,1.0);
  float ledge = paintSwath(p,float2(-.35*aspect,.015),float2(.22*aspect,.051),.21,6.0,tooth,oil,aa);
  col = paintLayer(col,under,ledge*cliff,.96);
  float sand = paintCoverage(y-shore,pressure,tooth,oil,aa);
  col = paintLayer(col,mix(paper,accent,.36),sand,1.0);
  float sunlit = paintSwath(p,float2(.12*aspect,.32),float2(.51*aspect,.11),.22,12.0,tooth,oil,aa);
  col = paintLayer(col,paper,sunlit*sand,1.0);
  float foam = paintCoverage(.022-abs(y-shore+.026+.025*shimmer*sin(x*12.0+t)),pressure,tooth,oil,aa);
  col = paintLayer(col,paper,foam*(1.0-cliff),.96);
  float streak = paintSwath(p+float2(-wind*shimmer,breath*.027*shimmer),float2(.22*aspect,-.015),float2(.31*aspect,.015),-.04,19.0,tooth,oil,aa);
  col = paintLayer(col,mix(paper,air,.49),streak*sea*(1.0-cliff)*(1.0-sand),.88);
  float wave = pigmentNoise(float2(p.x*8.0-wind*shimmer*8.0,p.y*65.0+breath*shimmer));
  float waterMask = sea*(1.0-cliff)*(1.0-sand);
  col = paintLayer(col,mix(air,paper,.58),smoothstep(.62,.86,wave)*waterMask,shimmer*.46);
  edge = 1.0-smoothstep(.002,.036,abs(y-shore));
  direction = mix(-.05,.24,sand);
 }
 // Scumbling: broad broken deposits at two directions, with local color only.
 // The relief is the differential of pigment thickness, not a moving light or embossed grid.
 float2 q = paintAxes(p,direction);
 float2 r = paintAxes(p,direction+1.04);
 float3 knife = paintNoise(q*float2(12.0,96.0)+float2(5.7,1.1));
 float3 bristle = paintNoise(r*float2(35.0,210.0)+float2(6.4,4.1));
 float scrape = pigmentFractal(q*float2(6.0,31.0)+float2(13.1,6.9));
 float contact = smoothstep(.47,.71,scrape+(tooth-.5)*.23);
 float skipped = smoothstep(.53,.83,tooth)*contact;
 col = paintLayer(col,mix(col,paper,.40),skipped,oil*(.31+.44*edge));
 float tint = smoothstep(.50,.77,pressure)*contact;
 col = paintLayer(col,mix(col,accent,.31),tint,oil*.62);
 // Grazing diffuse shading: sharp, shallow ridges and compressed fibre depressions.
 float thickness = smoothstep(.24,.77,pressure);
 float ridgeMask = smoothstep(.30,.73,scrape);
 float relief = .060*(knife.y-.8*knife.z)*ridgeMask*thickness+.033*(bristle.y-.6*bristle.z)*(1.0-ridgeMask)*thickness+.019*(ground.y-ground.z)*(1.0-.58*thickness)+.014*(fleck.y-fleck.z);
 col = clamp(col*(1.0+relief*(.40+.92*oil)),float3(0.0),float3(1.0));
 float incise = smoothstep(.66,.85,bristle.x)*smoothstep(.55,.79,scrape)*(1.0-contact);
 col = paintLayer(col,dark,incise,sketch*.30);
 // Stable support and brush relief: no global UV warp or time-dependent grain.
 return clamp(col,float3(0.0),float3(1.0));
}

kernel void lunaPaint(texture2d<float, access::write> target [[texture(0)]],
                      constant float4 *p [[buffer(0)]],
                      uint2 gid [[thread_position_in_grid]]) {
    uint w = target.get_width(), h = target.get_height();
    if (gid.x >= w || gid.y >= h) return;
    float2 resolution = float2(w,h);
    float2 uv = (float2(gid)+0.5f)/resolution;
    float3 paint = artMaterial(uv,resolution,p[0].xyz,p[1].xyz,p[2].xyz,p[3].xyz,p[4].xyz,
        0.0f,p[5].x,0.82f,0.18f,float4(0.0f,0.0f,0.0f,0.0f));
    target.write(float4(paint,1.0f),gid);
}
"""#
}
