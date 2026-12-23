extension ProviderStatus {
    /// Only compare fields used by the UI. Each reply still triggers a list hash check,
    /// and checkNewApps() requests its own activity timestamps.
    func shouldPublish(over previous: ProviderStatus?, forDisplay: Bool) -> Bool {
        guard let previous else { return true }
        if network != previous.network || configProblem != previous.configProblem
            || rules != previous.rules || interfaces != previous.interfaces || uid != previous.uid {
            return true
        }
        return forDisplay && (activeFlows != previous.activeFlows || recentFlows != previous.recentFlows)
    }
}
