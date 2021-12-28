CREATE FUNCTION stage.[fn_StripCharactersForTCS]
(
    @String NVARCHAR(MAX), 
	@ReplaceChar varchar(1)
)
RETURNS NVARCHAR(MAX)
AS
BEGIN

	select @String = replace(@String,'|NONASCII|',@ReplaceChar)
	return @String


END
go

dba.udfstagetodbo
