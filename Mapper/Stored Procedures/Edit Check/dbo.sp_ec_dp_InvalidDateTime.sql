/****** Object:  Stored Procedure dbo.sp_ec_codecheck_OptionsID    Script Date: 2002-05-24 5:38:02 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_dp_InvalidDateTime]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_dp_InvalidDateTime]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_codecheck_OptionsID    Script Date: 2002-05-24 5:38:02 PM ******/
CREATE PROCEDURE [dbo].[sp_ec_dp_InvalidDateTime]
(
		@intJobsID 		int,
		@intJobType   	int,
		@intTest		int = 0
)	

AS
/******************************************************************
Purpose :	This edit check will run prior to all logic in an inbound load to catalog bad date values
			error them out and remove the value from the field.

Inputs  :   intJobsID		- Jobs ID
			intJobType		- Data Processor Job Type
		
Returns :   None

Authors	:	Richard W Collins	09/19/2007	TD #2518 (BAEDI) and ITG #62383

History:	
			
Notes:		

Sample:

DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE @intTest		int

SET @intJobsID 			= xxx
SET @intJobType 		= 50
SET @intTest 			= 1


EXEC 	sp_ec_dp_InvalidDateTime @intJobsID, @intJobType. @intTest
*******************************************************************/

/*
DECLARE	@intEmployersID int
DECLARE	@intJobsID 		int
DECLARE @intTest		int

SET @intJobsID 			= xxx
SET @intJobType 		= 50
SET @intTest 			= 1

*/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @vcSQL 					varchar(8000)
DECLARE @vcMsg 					varchar(1000)


-- Inboud BAFF Job
IF(@intJobType = 50 OR @intJobType = 55)
BEGIN

	--Error Logging 
	SELECT	@intmapErrorCodesID 	= mapErrorCodesID,
			@cErrorTypeDflt 		= ErrorTypeDefault,
			@iInternalReviewDflt 	= InternalReviewDefault,
			@iExternalReviewDflt 	= ExternalReviewDefault
	FROM 	mapErrorCodes
	WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_dp_InvalidDateTime'

	SET @vcSQL = 	
		'
		UPDATE 	tn
		SET 	ErrorFlag = ' + CAST(@intmapErrorCodesID  as varchar) + ',
				Terminationdate = ''1/1/1900''
		FROM	BAFFInEmployees AS tn
		WHERE 	tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
		AND		CAST(tn.Terminationdate as datetime) < cast(''1/1/1900'' as datetime)
		'

	IF @intTest = 1
		PRINT (@vcSQL)
	ELSE
		EXEC (@vcSQL)

	IF @@ERROR != 0
		BEGIN
			SET @iErrNo = 1

			GOTO ERRORHANDLER
		END


	SET @vcSQL = 
		'
		INSERT INTO mapErrors 
		SELECT 	' + CAST(@intJobsID AS varchar) + ', ' + 
				CAST(@intmapErrorCodesID AS varchar) + 
				', RecordID, ''TerminationDate'', ''BAFFInEmployees'', Null, ''' +
				@cErrorTypeDflt + ''', ' + 
				CAST(@iInternalReviewDflt AS varchar) + ', ' + 
				CAST(@iExternalReviewDflt AS varchar) + '
		FROM	BAFFInEmployees AS tn
		WHERE 	tn.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
		AND		tn.Terminationdate = ''1/1/1900''
		AND		tn.ErrorFlag = ' + CAST(@intmapErrorCodesID  as varchar) + '
		'


	IF @intTest = 1
		PRINT (@vcSQL)
	ELSE
		EXEC (@vcSQL)


	IF @@ERROR != 0
		BEGIN
			SET @iErrNo = 2

			GOTO ERRORHANDLER
		END

END  -- If JobType is 50 or 55



RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_dp_InvalidDateTime :: Cannot update ErrorFlag using SQL statement ' + char(13) + @vcSQL

			WHEN 2 THEN 'sp_ec_dp_InvalidDateTime :: Cannot insert into mapErrors using SQL statement ' + char(13) + @vcSQL
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

