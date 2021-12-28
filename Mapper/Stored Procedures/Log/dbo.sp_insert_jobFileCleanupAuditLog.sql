CREATE PROCEDURE stage.sp_insert_jobFileCleanupAuditLog
(
	@mapJobsQueueID INT,
	@TestMode BIT,
	@JobID INT,
	@FilePath VARCHAR(255),
	@FileName VARCHAR(255),
	@FileSize BIGINT,
	@FileCreationDate DATETIME
)

AS

/*************************************************************************
Purpose :	Inserts a record into mapJobFileCleanupAuditLog
Inputs	:	
Returns	:	
Created	:	07/23/2013
History	:	

*************************************************************************/
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

BEGIN TRY

/*************************************************************************
 Insert SI Parameters into mapSiReportConfig
*************************************************************************/
INSERT INTO mapJobFileCleanupAuditLog
(
	 mapJobsQueueID
	,TestMode
	,JobID
	,FilePath
	,FileName
	,FileSize
	,FileCreationDate
)
SELECT
	 @mapJobsQueueID
	,@TestMode
	,@JobID
	,@FilePath
	,@FileName
	,@FileSize
	,@FileCreationDate

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
