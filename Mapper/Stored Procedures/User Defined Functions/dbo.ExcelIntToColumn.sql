CREATE FUNCTION stage.ExcelIntToColumn (@intVal int)  

RETURNS varchar(2) AS  

BEGIN 
	DECLARE @intValRemainingPart	int
	DECLARE @varExcelColumn			varchar(2)
	DECLARE @chrExcel				char

	SET	@intValRemainingPart = @intVal - 26

	IF(@intValRemainingPart <= 0)
		BEGIN
			SET @intVal			= @intVal + 64
			SET @varExcelColumn = CHAR(@intVal)
		END
	ELSE
		BEGIN
			SET	@intValRemainingPart	= @intVal - ((@intVal - 1) / 26) * 26
			SET @intValRemainingPart	= @intValRemainingPart + 64
			
			SET @intVal					= (@intVal - 1) / 26 + 64

			SET @varExcelColumn			= CHAR(@intVal)
			SET @varExcelColumn			= @varExcelColumn + CHAR(@intValRemainingPart)
		END


	RETURN @varExcelColumn
END




go
dba.stagetodbo
go
