CREATE PROCEDURE stage.sp_Update_Mapper_Data_CVS_Caremark_H03
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				02/08/2010	TD #3747 (BAEDI)	

History:	
								
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_CVS_Caremark_H03 131, 1322
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @intLogLoadID			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 133
	SET @intJobsID 				= 1317
*/


/*************************************************************************
	Set ClassDate to run date if class change and ClassDate on File
	equals ClassDate in Campus
*************************************************************************/

SET @varLogMsg = 'Set Class Date to File Run Date on ClassChange'

UPDATE	P
SET		ClassDate = convert(varchar,getdate(),101)
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON P.[SSN] = PC.[SSN]
WHERE	P.mapJobsID = @intJobsID 
AND		PC.[eeClassID] != P.[eeClassID]
AND		PC.[ClassDate]	= P.[ClassDate]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
			
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
