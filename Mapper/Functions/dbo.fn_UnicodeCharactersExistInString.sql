CREATE FUNCTION stage.fn_UnicodeCharactersExistInString
(
    @String NVARCHAR(MAX)
)
RETURNS bit
AS
BEGIN

	declare @CharList table (
		RowNum int identity(1,1),
		Position int
	)

	insert into @CharList
	select *
	from fn_UnicodeCharactersInString(@String)

	--declare @RecordCount int

	--select @RecordCount = count(*)
	--from @CharList

	declare @UnicodeFound bit = 0

	select @UnicodeFound = 1
	where exists (select 1 from @CharList)

	return @UnicodeFound


END
go

dba.udfstagetodbo
