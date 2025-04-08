function [shuffled_array] = Shuffle2(array,dim) 

if nargin < 2, [q,dim] = max(size(array)); end
length = size(array,dim);
[q,order] = sort(rand(1,length));

el = ':,';
E = [repmat(el,1,dim-1), '[', num2str(order), '],', repmat(el,1,ndims(array)-dim-1), ':'];

shuffled_array = eval(['array(', E, ')']);


end