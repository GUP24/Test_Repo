   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_BAFF_Load_Error_Status_Results]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_BAFF_Load_Error_Status_Results]
GO



CREATE PROCEDURE dbo.sp_util_BAFF_Load_Error_Status_Results
								(
								@intEmployersID as int,
								@intJobsID		as int
								)

WITH ENCRYPTION

AS


/******************************************************************
Purpose :	This Proc will Generate an Email for a Load that has > 20% Errors

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		6/7/2002

History:	

Notes:		
				
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@intTotalCount		int
DECLARE	@intErrorCount		int
DECLARE	@intTestMode		int
DECLARE	@intResult			int
DECLARE	@intNextYearMode	int
DECLARE	@intTrackChanges	int

--See if we are running in Test Mode
exec	sp_get_Job_Prefs	@intEmployersID, 
							@intJobsID,
							@intTestMode 		OUTPUT,
							@intNextYearMode	OUTPUT,
							@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
	END


IF	@intTestMode = 0

	BEGIN
	
	-- Get the Total Count of records in the Employee Table
	SELECT	@intTotalCount = COUNT(RecordID)
	FROM	BAFFInEmployees
	WHERE	mapEmployersID = @intEmployersID

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
		END

	--Make sure that there is more than one record in the table
	IF	@intTotalCount > 0 
		BEGIN

		SELECT	@intErrorCount = COUNT(RecordID)
		FROM	BAFFInEmployees
		WHERE	mapEmployersID = @intEmployersID
		AND		ErrorFlag = 1

			--Get the Result as a whole number
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 3
				GOTO ERRORHANDLER
			END

		SET	@intResult = ((CAST(@intErrorCount as float) / CAST(@intTotalCount as float)) * 100)
	
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4
				GOTO ERRORHANDLER
			END

		IF	@intResult >= 20
			BEGIN
			/******************************************************
			-- Error - The Error Count > 20%
			******************************************************/

			INSERT INTO mapJobsEmailRequests
					(
						[mapJobsID],
						[eeEmailTypesID],
						[SentFlag],
						[SentTime],
						[FullFileName],
						[EncryptFlag]
					)
					VALUES
					(
						@intJobsID,
						3,
						0,
						GetDate(),
						NULL,
						0
					)

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 5
					GOTO ERRORHANDLER
				END

			END
		END
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error Getting the TestMode'
			WHEN 2 THEN 'Error Counting the Total Records in the BAFF In Employee Table'
			WHEN 3 THEN 'Error Counting the Error Records in the BAFF In Employee Table'
			WHEN 4 THEN 'Error Computing the Error Percentage'
			WHEN 5 THEN 'Error Inserting the Record into the mapJobsEmailRequests Table'
			WHEN 6 THEN 'Error There was a general Error in the Routine'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

