export function validateCatalog(catalog) {
  for (const collection of ['destinations', 'packages']) {
    const rows = catalog[collection];
    if (!Array.isArray(rows) || rows.length === 0) throw new Error(`Missing ${collection}`);
    const ids = new Set();
    for (const row of rows) {
      if (!/^[A-Za-z0-9_-]+$/.test(row.id) || ids.has(row.id)) throw new Error(`Invalid or duplicate ${collection} id`);
      ids.add(row.id);
      const textKeys = collection === 'destinations' ? ['name', 'country', 'imageUrl'] : ['title', 'destination', 'imageUrl'];
      for (const key of textKeys) if (typeof row[key] !== 'string' || !row[key].trim()) throw new Error(`Missing ${key}`);
      if (!row.imageUrl.startsWith('https://')) throw new Error('Image URLs must use HTTPS');
      if (!Number.isFinite(row.rating) || row.rating < 0 || row.rating > 5 || typeof row.active !== 'boolean') throw new Error('Invalid rating or active state');
      if (collection === 'packages') {
        if (!Number.isFinite(row.pricePerPerson) || row.pricePerPerson <= 0 || !['USD','INR'].includes(row.currency)) throw new Error('Invalid price or currency');
        if (!Number.isInteger(row.durationDays) || row.durationDays < 1 || row.durationDays > 30 || typeof row.isHot !== 'boolean') throw new Error('Invalid package duration or deal state');
        if (!Array.isArray(row.includes) || row.includes.some(i => typeof i !== 'string' || !i.trim())) throw new Error('Invalid inclusions');
        if (!Array.isArray(row.dayPlan) || row.dayPlan.length !== row.durationDays) throw new Error('Invalid day plan');
        for (const [i,day] of row.dayPlan.entries()) {
          if (!day || day.day !== i + 1 || typeof day.title !== 'string' || !day.title.trim() || day.title.length > 120
            || !Array.isArray(day.activities) || day.activities.length < 1 || day.activities.length > 4
            || day.activities.some(a => typeof a !== 'string' || !a.trim() || a.length > 120)) throw new Error('Invalid day plan');
        }
        if (row.dayPlan.reduce((n,d) => n + d.activities.length,0) > 60) throw new Error('Invalid day plan');
      } else if (!Number.isInteger(row.reviewCount) || row.reviewCount < 0) throw new Error('Invalid review count');
      if (!Array.isArray(row.categories) || !row.categories.length || row.categories.some(c => !['mountains','trekking','sightseeing','beach','river','heritage','wildlife','city','food'].includes(c))) throw new Error('Invalid categories');
      if (collection === 'destinations') {
        if (!['popular','underrated','hiddenGem'].includes(row.group) || typeof row.description !== 'string') throw new Error('Invalid discovery metadata');
        if (!Number.isFinite(row.budgetPerDay) || row.budgetPerDay < 0 || !['INR','USD'].includes(row.budgetCurrency)) throw new Error('Invalid daily budget');
        if (!Number.isInteger(row.suggestedMinutes) || row.suggestedMinutes < 15 || row.suggestedMinutes > 600) throw new Error('Invalid suggested duration');
      }
    }
  }
  return catalog;
}
