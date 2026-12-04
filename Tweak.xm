// Tweak.xm — Aurora 极光 · dylib 版（可用签名工具注入）
//
// 和 js 版逻辑一致：判定放行、状态不动、本地造数。
// 区别：编译成 .dylib 后随 IPA 注入，不需要 frida。
//
// 编译（电脑上，装好 theos）:
//   export THEOS=~/theos && make package
// 产物: packages/com.yg.aurora_2.0.0_*.deb 里有 .dylib
//
// 不写死类名：全靠运行时枚举 + 名字规则匹配，所以不挑版本。

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <substrate.h>
#import <UIKit/UIKit.h>
#include <limits.h>

// ---------------- 配置（由 Panel.xm 的设置面板控制） ----------------
extern long long AuroraDiamond(void);
extern long long AuroraLevel(void);
extern BOOL AuroraBool(NSString *key, BOOL dflt);
extern void AuroraSetBool(NSString *key, BOOL v);

#define kDiamonds  AuroraDiamond()
#define kLevel     AuroraLevel()
#define kRank      ((long long)1)


#define AURORA_LOG(fmt, ...) NSLog(@"[Aurora] " fmt, ##__VA_ARGS__)

// ---------------- 名字规则 ----------------
static BOOL HasAny(NSString *s, NSArray<NSString *> *words) {
    NSString *low = [s lowercaseString];
    for (NSString *w in words) if ([low containsString:w]) return YES;
    return NO;
}
static BOOL IsDiamondKey(NSString *k) {
    return HasAny(k, @[@"diamond", @"coin", @"bean", @"balance", @"gold", @"money", @"wallet"]);
}
static BOOL IsLevelKey(NSString *k) {
    return HasAny(k, @[@"level", @"lv", @"grade", @"noble", @"vip", @"badge", @"honor"]);
}
static BOOL IsRankKey(NSString *k) {
    return HasAny(k, @[@"rank", @"ranking", @"position", @"order_index"]);
}
static BOOL IsListKey(NSString *k) {
    return HasAny(k, @[@"rank_list", @"ranking_list", @"leaderboard", @"top_list", @"user_list"]);
}
// 状态类：绝对不动（榜单/徽章的数据源）
static BOOL IsStateName(NSString *s) {
    return HasAny(s, @[@"level", @"rank", @"badge", @"score", @"status", @"state",
                       @"expire", @"remain", @"balance", @"coin", @"diamond", @"gift"]);
}

// ---------------- JSON 改写 ----------------
static NSNumber *N(long long v) { return [NSNumber numberWithLongLong:v]; }

static id AuroraRewrite(id obj, int depth);

static id AuroraRewriteArray(NSArray *arr, int depth) {
    NSMutableArray *out = nil;
    for (NSUInteger i = 0; i < arr.count; i++) {
        id el = arr[i];
        id ne = AuroraRewrite(el, depth + 1);
        if (ne != el) {
            if (!out) out = [arr mutableCopy];
            out[i] = ne;
        }
    }
    return out ?: arr;
}

static void AuroraInjectSelf(NSMutableDictionary *dict, NSString *key, NSMutableArray *arr) {
    if (!AuroraBool(@"aurora.rankOn", YES) || arr.count == 0) return;
    id first = arr.firstObject;
    if (![first isKindOfClass:[NSDictionary class]]) return;
    for (NSUInteger i = 0; i < MIN(arr.count, 50); i++) {
        id el = arr[i];
        if (![el isKindOfClass:[NSDictionary class]]) continue;
        if ([el[@"rank"] longLongValue] == kRank) return;   // 已经有自己
    }
    NSMutableDictionary *me = [first mutableCopy];
    for (NSString *k in @[@"rank", @"ranking", @"rank_no", @"position"])
        if (me[k]) me[k] = N(kRank);
    for (NSString *k in @[@"score", @"amount", @"diamond", @"coins", @"value", @"total"])
        if (me[k]) me[k] = N(kDiamonds);
    [arr insertObject:me atIndex:0];
    AURORA_LOG(@"榜单注入 %@", key);
}

static id AuroraRewriteDict(NSDictionary *dict, int depth) {
    if (depth > 4) return dict;
    NSMutableDictionary *out = nil;
    for (NSString *key in dict.allKeys) {
        id val = dict[key];
        id nv = val;
        if ([val isKindOfClass:[NSNumber class]]) {
            long long target = LLONG_MIN;
            if (IsDiamondKey(key)) target = kDiamonds;
            else if (IsLevelKey(key)) target = kLevel;
            else if (IsRankKey(key)) target = kRank;
            if (target != LLONG_MIN && [val longLongValue] != target) {
                nv = N(target);
                AURORA_LOG(@"JSON %@: %@ → %lld", key, val, target);
            }
        } else if ([val isKindOfClass:[NSArray class]]) {
            nv = AuroraRewriteArray(val, depth);
            if (nv != val && IsListKey(key)) AuroraInjectSelf(nv, key, (NSMutableArray *)nv);
        } else if ([val isKindOfClass:[NSDictionary class]]) {
            nv = AuroraRewriteDict(val, depth + 1);
        }
        if (nv != val) {
            if (!out) out = [dict mutableCopy];
            out[key] = nv;
        }
    }
    return out ?: dict;
}

static id AuroraRewrite(id obj, int depth) {
    if (depth > 4) return obj;
    if ([obj isKindOfClass:[NSDictionary class]]) return AuroraRewriteDict(obj, depth);
    if ([obj isKindOfClass:[NSArray class]]) return AuroraRewriteArray(obj, depth);
    return obj;
}

// +[NSJSONSerialization JSONObjectWithData:options:error:]
static id (*orig_JSON)(Class, SEL, NSData *, NSInteger, NSError **);
static id hook_JSON(Class self, SEL _cmd, NSData *data, NSInteger opts, NSError **err) {
    id obj = orig_JSON(self, _cmd, data, opts, err);
    if (!obj) return obj;
    @try { return AuroraRewrite(obj, 0); } @catch (NSException *e) { return obj; }
}

// ---------------- 判定放行 ----------------
static BOOL hook_YES(id self, SEL _cmd) { return YES; }

static BOOL IsPredicate(NSString *sel) {
    NSString *low = [sel lowercaseString];
    for (NSString *p in @[@"is", @"has", @"can", @"should", @"need",
                          @"check", @"verify", @"valid", @"unlock", @"owned"])
        if ([low hasPrefix:p]) return YES;
    return NO;
}
static BOOL IsLicenseName(NSString *s) {
    return HasAny(s, @[@"licen", @"card", @"activ", @"entitle", @"purchase", @"receipt", @"paywall"]);
}

// ---------------- 本地 getter ----------------
static long long hook_Q(id self, SEL _cmd) { return kDiamonds; }
static long long hook_Level(id self, SEL _cmd) { return kLevel; }
static long long hook_Rank(id self, SEL _cmd) { return kRank; }

// ---------------- 运行时装配 ----------------
static void AuroraInstall(void) {
    if (!AuroraBool(@"aurora.giftOn", YES) && kDiamonds <= 0) return;

    Class J = objc_getClass("NSJSONSerialization");
    if (J && kDiamonds > 0) {
        SEL sel = @selector(JSONObjectWithData:options:error:);
        MSHookMessageEx(object_getClass(J), sel, (IMP)hook_JSON, (IMP *)&orig_JSON);
        AURORA_LOG(@"JSON 钩子已挂");
    }

    int count = objc_getClassList(NULL, 0);
    if (count <= 0) return;
    Class *classes = (Class *)malloc(sizeof(Class) * count);
    count = objc_getClassList(classes, count);
    int hooked = 0;

    for (int i = 0; i < count; i++) {
        Class c = classes[i];
        const char *cname = class_getName(c);
        if (!cname) continue;
        NSString *cls = [NSString stringWithUTF8String:cname];
        BOOL licenseClass = IsLicenseName(cls);
        BOOL dataClass = HasAny(cls, @[@"diamond", @"coin", @"balance", @"wallet",
                                       @"bean", @"gift", @"rank", @"leader", @"badge"]);

        unsigned int mc = 0;
        Method *ms = class_copyMethodList(c, &mc);
        for (unsigned int j = 0; j < mc; j++) {
            SEL sel = method_getName(ms[j]);
            NSString *s = NSStringFromSelector(sel);
            if ([s rangeOfString:@":"].location != NSNotFound) continue;   // 只挂无参
            const char *types = method_getTypeEncoding(ms[j]);
            if (!types) continue;

            // 判定：返回 BOOL 的授权检查
            if (AuroraBool(@"aurora.giftOn", YES) && licenseClass && IsPredicate(s) && !IsStateName(s)) {
                if (types[0] == 'c' || types[0] == 'B') {
                    MSHookMessageEx(c, sel, (IMP)hook_YES, NULL);
                    hooked++;
                }
                continue;
            }

            // 本地造数：返回数字的余额/等级/名次
            if (dataClass && (types[0] == 'q' || types[0] == 'Q' || types[0] == 'i' || types[0] == 'I')) {
                if (HasAny(s, @[@"diamond", @"coin", @"balance", @"wallet", @"bean"]))
                    { MSHookMessageEx(c, sel, (IMP)hook_Q, NULL); hooked++; }
                else if (HasAny(s, @[@"level", @"vip", @"noble", @"badge"]))
                    { MSHookMessageEx(c, sel, (IMP)hook_Level, NULL); hooked++; }
                else if (HasAny(s, @[@"rank"]))
                    { MSHookMessageEx(c, sel, (IMP)hook_Rank, NULL); hooked++; }
            }
        }
        free(ms);
    }
    free(classes);
    AURORA_LOG(@"装配完成，挂了 %d 个方法", hooked);
}

// ---------------- 入口 ----------------
__attribute__((constructor)) static void AuroraInit(void) {
    @autoreleasepool {
        AURORA_LOG(@"启动 diamond=%lld level=%lld rank=%lld", kDiamonds, kLevel, kRank);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ AuroraInstall(); });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ AuroraInstall(); });
    }
}
