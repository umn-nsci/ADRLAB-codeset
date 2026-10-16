function Write_JSON_Channel_Map(fn, J)

str = jsonencode(J,"PrettyPrint", true);
fid = fopen(fn,'wt');
fprintf(fid,'%s',str);
fclose(fid);