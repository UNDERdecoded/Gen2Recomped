-- Adventure Red terrain capability record.
-- The patched ROM identifies the six selected opening maps. The generic
-- role/elevation renderer builds terrain terraces, but no map-specific
-- authored terrace override has been traced to these maps' own ROM data.
-- Keep this override table unresolved and empty.
return {
  version = 1,
  game = "adventure_red",
  rom_sha1 = "b787edeb95f8b606ff33caaab3b257f24db6825c",
  source = "Patched Adventure Red ROM; map-specific terrace overrides pending",
  mapping_status = "unresolved",
  maps = {},
}
