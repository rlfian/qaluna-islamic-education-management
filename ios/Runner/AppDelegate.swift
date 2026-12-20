import ContactsUI
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let contactPicker = ContactPicker()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "qaluna/contact_picker",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [contactPicker] call, result in
      if call.method == "pickPhone" {
        contactPicker.pick(result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// The system picker shares only the chosen number, so the app does not ask
/// for access to Contacts.
private final class ContactPicker: NSObject, CNContactPickerDelegate {
  private var pending: FlutterResult?

  func pick(_ result: @escaping FlutterResult) {
    finish(nil)
    guard var presenter = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .flatMap({ $0.windows })
      .first(where: { $0.isKeyWindow })?.rootViewController
    else {
      result(FlutterError(code: "NO_CONTACT_APP", message: "No window to present from", details: nil))
      return
    }
    while let next = presenter.presentedViewController { presenter = next }
    pending = result
    let picker = CNContactPickerViewController()
    picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
    picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    finish(nil)
  }

  func contactPicker(_ picker: CNContactPickerViewController, didSelect property: CNContactProperty) {
    guard let number = property.value as? CNPhoneNumber else {
      finish(nil)
      return
    }
    let name = CNContactFormatter.string(from: property.contact, style: .fullName) ?? ""
    finish(["name": name, "phone": number.stringValue])
  }

  private func finish(_ value: [String: String]?) {
    pending?(value)
    pending = nil
  }
}
