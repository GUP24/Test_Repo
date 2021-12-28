CREATE FUNCTION stage.fn_UnicodeCharactersInString
(
    @String NVARCHAR(MAX)
)
RETURNS @CharList table (
		Position int
	)
AS
BEGIN

	declare @position int = 1


	while @position <= datalength(@string)
	begin
		insert @CharList
		select @position as Position
		where unicode(substring(@string,@position,1)) not between 32 and 126

		select @position = @position + 1
	end

	return 



END
go

dba.udfstagetodbo
