-- The big tables of the rooms, cell by cell: { secondary, { [metatile] = open edges (L R T B) } }.  Models `tablecell` / `deskcell` in gen_setpieces.lua.
return {
  white = {
    ['02D50C4'] = { [661] = 'LT', [246] = 'T', [662] = 'RT', [244] = 'L', [247] = '', [245] = 'R', [649] = 'LB', [663] = 'B', [650] = 'RB' },
    ['02D4F2C'] = { [707] = 'LT', [709] = 'T', [708] = 'RT', [710] = 'L', [714] = '', [711] = 'R', [715] = 'LB', [717] = 'B', [716] = 'RB', [733] = 'LB', [734] = 'B', [735] = 'RB' },
    ['02D4ECC'] = { [666] = 'LT', [667] = 'T', [668] = 'RT', [671] = 'L', [247] = '', [725] = '', [679] = 'R', [674] = 'LB', [675] = 'B', [676] = 'RB', [697] = '', [699] = 'L', [701] = 'L',
                    [705] = 'L', [700] = 'R', [704] = 'R', [762] = 'LR', [763] = 'LR', [806] = 'LR', [768] = 'LB', [769] = 'B', [770] = 'RB', [870] = 'LT', [871] = 'RT', [878] = 'LB', [879] = 'RB',
                    [910] = 'LT', [911] = 'T', [919] = 'RT', [916] = 'LB', [917] = 'B', [918] = 'RB' },
  },
  -- { top, the floor cell below with the desk's front edge, left end, right end }
  desk = { { 663, 674, true, false }, { 698, 702, false, false }, { 670, 676, false, false }, { 671, 677, false, true } },
}
