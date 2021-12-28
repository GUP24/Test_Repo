create procedure stage.sp_br_Friedkin_S20_Confirmation_Mailers
	(
		@intEmployersID	as int,
		@intJobsID 		as int
	)

AS

/******************************************************************
Purpose :	This Proc contains all formatting code

Inputs  :   JobID
		
Returns :   None

Authors	:	Thuy Bui		10/16/2006

History:	

Notes:		

Sample:

exec 	sp_br_Friedkin_S20_Confirmation_Mailers	80, 944
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(200)

DECLARE	@intLogLoadID		int


/*
DECLARE @intJobsID 		as int
DECLARE @intEmployersID	as int

SELECT	@intEmployersID = 80
SELECT	@intJobsID 		= 944
*/

SELECT	top 1 @intLogLoadID = mapFileLoadLogID
FROM	DataOutFriedkinS20ESOConfirmMailer
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		BUSINESS RULE
		DataOutFriedkinS20ESOConfirmMailer
*************************************************************************/
SET @varLogMsg = 'Business Rules'


EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEBasicLifeADDVolume'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEGSRADDVolume'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEVoluntaryLifeVolume'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'SPVoluntaryLifeVolume'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'CHVoluntaryLifeVolume'	


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEPerPayperiodcostofLifeADDPlan',		10,	1
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEPerPayperiodcostofGSRADDPlan',		10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'EEPerPayperiodcostofVoluntaryLifePlan',	10,	1
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'SPPerPayperiodcostofVoluntaryLifePlan',	10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'CHPerPayperiodcostofVoluntaryLifePlan',	10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'TotalPerpayperiodcostofallplans',		10,	1	


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc21'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc22'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc23'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc24'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc25'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc26'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutFriedkinS20ESOConfirmMailer', 'Misc27'	


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
