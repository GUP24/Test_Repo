CREATE PROCEDURE stage.sp_update_Job_Registry_Value
(
	@intJobID int,
	@varKeyValue varchar(255),
	@varValue varchar(255)
)
AS
/*************************************************************************
Purpose :	Updates the job registry with the key/value pair passed in
Inputs	:	
Returns	:	
Created	:	06/12/2013
History	:	

*************************************************************************/
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

IF NOT EXISTS (SELECT 1 FROM mapJobsRegistry WHERE mapJobsID = @intJobID AND KeyValue = @varKeyValue)
BEGIN
	INSERT INTO mapJobsRegistry
	(
		 mapJobsID
		,mapEmployersID
		,KeyValue
		,Value
		,DataChangeDate
		,AuditLogonID
	)
	SELECT 
		 mapJobsID
		,mapEmployersID
		,@varKeyValue
		,@varValue
		,GETDATE()
		,SUSER_SNAME()
	FROM mapJobs
	WHERE mapJobsID = @intJobID
END
ELSE
BEGIN
	UPDATE mapJobsRegistry
	SET Value = @varValue,
		DataChangeDate = GETDATE(),
		AuditLogonID = SUSER_SNAME()
	WHERE mapJobsID = @intJobID
		AND KeyValue = @varKeyValue
END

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
