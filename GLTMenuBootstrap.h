#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Builds the demo menu once and shows it on the main thread.
/// Call this from your own injector/loader or menu button.
/// Safe to call repeatedly.
void GLTMenuStart(void);

#ifdef __cplusplus
}
#endif
