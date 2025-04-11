function displayKeys()
    prevKeys = [];
    while true
        [keyIsDown, ~, keys] = getKey();
        if ~keyIsDown; continue; end
        if prevKeys ~= keys; disp(keys); end
        prevKeys = keys;
    end
end