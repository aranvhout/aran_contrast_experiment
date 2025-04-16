function secs = waitTrigger(inScanner)
    arguments
        inScanner (1,1) logical = true
    end



% Function waits for trigger from the Prisma scanner (a '5') at the DCCN.
% (Re)created by Ruben van Bergen on February 19, 2013.

KbName('UnifyKeyNames');
trigger = false;

while ~trigger
    [keyIsDown, secs, keyCode] = KbCheck(-3);
    if keyIsDown
        key = KbName(keyCode);        
        if inScanner
            if any(strcmpi(key, '5%'))  % use 'any' operator in case there happen to be 2 keys (i.e. a trigger concurrently with a button press)               
                trigger = true;
            end                
        else
            trigger = true;  % if we're not in the scanner then any key will do       
        end
    end    
end

end

