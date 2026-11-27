from diagnostics.observe import observe, rejected
from markets.returns import compare,path




def opening(loss):
    return path([-loss,100*loss/(100-loss)])


observe('Include starting wealth in the drawdown peak', [opening(20),opening(50)], [[0, -20], [0, -50]])
