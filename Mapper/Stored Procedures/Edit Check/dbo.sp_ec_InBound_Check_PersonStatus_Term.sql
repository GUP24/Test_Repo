create procedure stage.sp_ec_InBound_Check_PersonStatus_Term (
	@intEmployersID 			int,
	@intJobsID 					int,
	@varTableName 				varchar(50),
	@chrSSN						char(11),
	@RetVal						int		OUTPUT
	)
	
 

AS


SET NOCOUNT ON

DECLARE @intMapErrorCodesID 		int
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int

DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)

DECLARE @intErrorFlag				int
DECLARE	@intReturn					int

DECLARE @intRecordID				int


--Set the Default for the Update Flag
SET @intErrorFlag = 0
SET	@RetVal = 0
SET	@intRecordID = NULL

--Get the RecordID from the BAFF Table
IF @varTableName = 'BAFFInEmployees'
	BEGIN
	
	SELECT @intRecordID = RecordID
	FROM   BAFFInEmployees
	WHERE  mapEmployersID = @intEmployersID
	AND    mapJobsID = @intJobsID
	AND    SSN = @chrSSN
	
	END
	
IF @intRecordID = NULL 
	BEGIN
		SET @RetVal = 0
		
		RETURN
	END
	

EXEC sp_map_InsertError @intJobsID, 'sp_ec_InBound_Check_PersonStatus_Term', @intRecordID, 'ClassID', @varTableName

SET @intErrorFlag = 1


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END


IF @intErrorFlag = 1
	BEGIN
		SET @varSelect = 
			'UPDATE ' + @varTableName + '
			SET 	ErrorFlag = 1 
			WHERE 	mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
			AND  	mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
			AND 	RecordID = ' + CAST(@intRecordID AS VARCHAR) + '
			AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)'

		-- PRINT (@varSelect)
		EXEC(@varSelect)
	END


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


IF @intErrorFlag = 0
	SET @RetVal = 1
	

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_InBound_Check_PersonStatus_Term :: Problem executing sp_map_InsertError'

			WHEN 2 THEN 'sp_ec_InBound_Check_PersonStatus_Term :: Cannot update error flag using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN







go
dba.stagetodbo
go
