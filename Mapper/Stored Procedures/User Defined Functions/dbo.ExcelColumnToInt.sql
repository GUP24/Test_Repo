SET ANSI_NULLS OFF
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE FUNCTION [dbo].[ExcelColumnToInt] (@varExcelColumn varchar(2))  

RETURNS int AS  

BEGIN 


	DECLARE @intLen		int
	DECLARE @intVal		int
	DECLARE @chrExcel	char

	SET	@intLen = Len(@varExcelColumn)

	IF(@intLen = 1)
	BEGIN
		
		SET @chrExcel = UPPER(@varExcelColumn)
		
		SELECT	@intVal = ASCII(@chrExcel) - 64

	END
	ELSE
	BEGIN
		SET @chrExcel = UPPER(RIGHT(@varExcelColumn,1))
		
		SELECT	@intVal = ASCII(@chrExcel) - 64

		SET @chrExcel = UPPER(LEFT(@varExcelColumn,1))

		SELECT	@intVal = (ASCII(@chrExcel) - 64) * 26 + @intVal
	END


	RETURN @intVal
END