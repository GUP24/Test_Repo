CREATE PROCEDURE Stage.sp_834_InsertDTP_FileEffectiveDate
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@varDTP01			varchar(30),
								@varDTP03			varchar(30),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric	--STRecordID
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intValidSegment	int
DECLARE	@varTimeCode		varchar(15)
DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int

SET		@intLoopID = 3
SET		@intSegmentID = 4

EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	EXEC sp_834_InsertDTP	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
							@intLoopID, 
							@intSegmentID, 
							@varDTP01, 
							@varDTP03, 
							@numIsaRecordID, @numGsRecordID, @numStRecordID, @numParentRecordID
	
	RETURN @@IDENTITY

	END



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO