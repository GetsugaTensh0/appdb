//
//  QueuedApps.swift
//  appdb
//
//  Created by ned on 22/04/2019.
//  Copyright © 2018 ned. All rights reserved.
//

import UIKit

class QueuedApps: LoadingCollectionView {

    private var requestedApps = [RequestedApp]()

    convenience init() {
        self.init(collectionViewLayout: UICollectionViewFlowLayout())
    }

    override func viewDidLoad() {
        self.hasSegment = true
        super.viewDidLoad()

        // Collection View
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.collectionViewLayout = layout
        collectionView.contentInset.bottom = 25 ~~ 15

        // UI
        view.theme_backgroundColor = Color.tableViewBackgroundColor
        collectionView.theme_backgroundColor = Color.tableViewBackgroundColor
        collectionView.register(QueuedDownloadsCell.self, forCellWithReuseIdentifier: "queuedDownloadsCell")

        setErrorMessageIfEmpty()

        // Resume any pending queued app
        for resumableApp in Preferences.resumeQueuedApps {
            ObserveQueuedApps.shared.addApp(app: resumableApp)
        }
        // And then clear all queued apps from UserDefaults
        Preferences.removeAll(.resumeQueuedApps)

        // Update collection view every time new data comes
        ObserveQueuedApps.shared.onUpdate = { [unowned self] apps in
            self.updateCollection(with: apps)
        }

        // Show apps already queued (e.g. an install started from Details) right away.
        if !ObserveQueuedApps.shared.requestedApps.isEmpty {
            updateCollection(with: ObserveQueuedApps.shared.requestedApps)
        }
    }

    // MARK: - Update source

    private func updateCollection(with apps: [RequestedApp]) {
        if !requestedApps.isEmpty || !apps.isEmpty {
            let diff = Diff(from: requestedApps, to: apps)
            let animated = requestedApps.isEmpty

            requestedApps = apps
            if !isDone { state = .done(animated: animated) }
            collectionView.reloadData()

            if requestedApps.isEmpty {
                setErrorMessageIfEmpty()
            }
        } else {
            setErrorMessageIfEmpty()
        }
    }

    private func setErrorMessageIfEmpty() {
        let noQueuesMessage = "No queued downloads".localized()
        let hint = "Install or reinstall an app to track signing and install progress here".localized()
        if case LoadingCollectionView.State.error(noQueuesMessage, _, _) = state {} else {
            state = .error(first: noQueuesMessage, second: hint, animated: false)
        }
    }

    // MARK: - Orientation change

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            if !self.isLoading {
                self.collectionView.collectionViewLayout.invalidateLayout()
                self.collectionView.collectionViewLayout = self.layout
            }
        })
    }

    // MARK: - Collection view delegate

    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        1
    }

    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        (isLoading || hasError) ? 0 : requestedApps.count
    }

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard !isLoading, let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "queuedDownloadsCell", for: indexPath) as? QueuedDownloadsCell else { return UICollectionViewCell() }
        cell.configure(with: requestedApps[indexPath.row])
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard requestedApps.indices.contains(indexPath.row) else { return }
        ObserveQueuedApps.shared.openInstallPrompt(for: requestedApps[indexPath.row])
    }
}

// MARK: - ETCollectionViewDelegateWaterfallLayout

extension QueuedApps: ETCollectionViewDelegateWaterfallLayout {
    var margin: CGFloat {
        UIApplication.shared.statusBarOrientation.isLandscape && Global.hasNotch ? 60 : (20 ~~ 15)
    }

    var topInset: CGFloat {
        Global.isIpad ? 25 : 15
    }

    var layout: ETCollectionViewWaterfallLayout {
        let layout = ETCollectionViewWaterfallLayout()
        layout.minimumColumnSpacing = 20 ~~ 15
        layout.minimumInteritemSpacing = 15 ~~ 10
        layout.sectionInset = UIEdgeInsets(top: topInset, left: margin, bottom: topInset, right: margin)
        layout.columnCount = UIApplication.shared.statusBarOrientation.isPortrait ? 1 : 2
        return layout
    }

    var itemDimension: CGFloat {
        if UIApplication.shared.statusBarOrientation.isPortrait {
            return view.bounds.width - margin * 2
        } else {
            return (view.bounds.width / 2) - margin * 1.5
        }
    }

    func collectionView(_ collectionView: UICollectionView, layout: UICollectionViewLayout, sizeAt indexPath: IndexPath) -> CGSize {
        CGSize(width: itemDimension, height: (75 ~~ 65) + (15 ~~ 12) * 2)
    }
}
