create function stage.fnReplaceAll
(
	@input varchar(max),
	@match_pattern varchar(max),
	@match_length int,
	@replace_value varchar(max)
)
returns varchar(max)
begin
	declare @output varchar(max) = '',
			@input_copy varchar(max) = @input,
			@match_ix int;

	set @match_ix = patindex(@match_pattern, @input_copy);

	while @match_ix > 0
	begin
		set @output = @output + substring(@input_copy, 1, @match_ix -1) + @replace_value;
		set @input_copy = substring(@input_copy, @match_ix + @match_length, len(@input_copy));

		set @match_ix = patindex(@match_pattern, @input_copy);
	end

	set @output = @output + @input_copy;

	return @output;
end
go

dba.udfstagetodbo
