import UIKit

final class MainTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = AppColor.background
        tabBar.standardAppearance = tabAppearance
        tabBar.scrollEdgeAppearance = tabAppearance
        tabBar.tintColor = AppColor.textPrimary
        tabBar.unselectedItemTintColor = AppColor.textSecondary

        viewControllers = [
            navigation(profile),
            navigation(catalog),
            navigation(cart),
            navigation(statistics)
        ]
        selectedIndex = 1
    }

    private var profile: UIViewController {
        let controller = SectionPlaceholderViewController(
            title: "Профиль",
            message: "Профиль входит в другой эпик"
        )
        controller.tabBarItem = UITabBarItem(
            title: "Профиль",
            image: UIImage(systemName: "person.crop.circle"),
            tag: 0
        )
        return controller
    }

    private var catalog: UIViewController {
        let controller = CatalogViewController(viewModel: CatalogViewModel())
        controller.tabBarItem = UITabBarItem(
            title: "Каталог",
            image: UIImage(systemName: "square.stack"),
            tag: 1
        )
        return controller
    }

    private var cart: UIViewController {
        let controller = SectionPlaceholderViewController(
            title: "Корзина",
            message: "Корзина входит в другой эпик"
        )
        controller.tabBarItem = UITabBarItem(
            title: "Корзина",
            image: UIImage(systemName: "bag"),
            tag: 2
        )
        return controller
    }

    private var statistics: UIViewController {
        let controller = SectionPlaceholderViewController(
            title: "Статистика",
            message: "Статистика входит в другой эпик"
        )
        controller.tabBarItem = UITabBarItem(
            title: "Статистика",
            image: UIImage(systemName: "flag"),
            tag: 3
        )
        return controller
    }

    private func navigation(_ root: UIViewController) -> UINavigationController {
        let navigation = UINavigationController(rootViewController: root)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = AppColor.background
        appearance.titleTextAttributes = [.foregroundColor: AppColor.textPrimary]
        appearance.largeTitleTextAttributes = [.foregroundColor: AppColor.textPrimary]
        navigation.navigationBar.standardAppearance = appearance
        navigation.navigationBar.scrollEdgeAppearance = appearance
        navigation.navigationBar.compactAppearance = appearance
        navigation.navigationBar.tintColor = AppColor.textPrimary
        navigation.navigationBar.prefersLargeTitles = true
        return navigation
    }
}
