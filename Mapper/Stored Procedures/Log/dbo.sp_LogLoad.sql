CREATE procedure [stage].[sp_LogLoad] 
(
	@EmployersId int,
	@JobId int,
	@FileName varchar(255),
	@FileSize NUMERIC(9),
	@FileDateTime smalldatetime,
	@TableName varchar(255)
)
			     
/******************************************************************
Purpose :   This is called when the load process begins.  
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Logs the information into mapFileLoadLog
		3.  Returns the Max + 1 LoadID

Inputs  :   	EmployersID
		JobID
		The name of the file that is loaded
		The Size of the file that is loaded
		The File Date/Time that is being loaded
		The Table where the file is being loaded
		
Returns :   LoadID = Max + 1 from the mapFileLoadLogID

History	:	Jeremy Gannaway		08/12/2012 (QC# 164803)
			-Added a call to sp_insert_mapFileLoadLog 
*******************************************************************/

AS

Declare @LoadDateTime smalldatetime
Declare @LoadId int
DECLARE @sql_stmt nvarchar(500)

SET NOCOUNT ON

SELECT @LoadDateTime = GETDATE()

--Make sure that a Table Is Passed into the Function
IF @TableName IS NOT NULL
BEGIN
	SELECT @sql_stmt = 'DELETE ' + @TableName + 
			   ' WHERE mapEmployersID = ' + CAST(@EmployersId as VARCHAR) +
			   ' AND   MapJobsId = ' + CAST(@JobId as VARCHAR)
	exec (@sql_stmt)
END

EXEC sp_insert_mapFileLoadLog @JobId, @FileName, @FileSize, @FileDateTime, @LoadDateTime, @LoadId output

--Keep this around for the VB Code
SELECT @LoadId

RETURN @LoadID

GO

EXEC DBA.StageToDBO

GO
