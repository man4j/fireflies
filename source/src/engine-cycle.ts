const firingOrder = [1,3,4,2]
export const phaseOffsets = firingOrder.map((_,i)=>firingOrder.indexOf(i+1))
