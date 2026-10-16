% RunClustBatch_Intan2TT

RunClustBatch('fcTT', FindFiles('*.intan_TT'), 'LoadingEngine', 'Load_Intan_TT', 'minClusters', 5, 'maxClusters', 30, ...
    'featuresToCompute', {'feature_Valley', 'feature_WavePC1', 'feature_Time'});