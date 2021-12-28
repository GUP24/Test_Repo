CREATE PROCEDURE [dbo].[sp_TCS_JobLogic_Caseys_T01]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the TCS data feed 
			from Casey's Gneral Store to Unum's Navilink system

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		TD #3520		07/01/2009

History:	Richard W Collins		TD #3520		08/20/2009
			Modified to add mapping for Product 68
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 131
SET		@intJobsID 			= 1303
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_TCS_JobLogic_Caseys_T01]			@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 133
	SET		@intJobsID 			= 1312
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/



SET NOCOUNT ON

SET @varStoredProc = 'sp_TCS_JobLogic_Caseys_T01'

/********************************************************************************************

	 	TCS Field Mappings
	 	
********************************************************************************************/	
SET @varLogMsg = 'TCS Field Mappings for EmployeeID and EmployeeIDType Demo records'

UPDATE	DO
SET 	EmployeeID 			= P.[EmployerKey],
		EmployeeIDType 		= 'EEID'
FROM	DataOutTCSDemo DO
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(P.[EmployerKey],'') != ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'TCS Field Mappings for Demo records'

UPDATE	DO
SET 	WorkStateProvince 	= CASE WHEN ISNULL(PIV.[InfoField1],'') = '' THEN P.[State] ELSE PIV.[InfoField1] END
FROM	DataOutTCSDemo DO
		INNER JOIN Persons P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN PersonInfoValue50 PIV
			ON PIV.PersonsID = P.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'TCS Field Mappings for EmployeeID Coverage records'

UPDATE	DO
SET 	EmployeeID 			= P.[EmployerKey]
FROM	DataOutTCSCoverage DO
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(P.[EmployerKey],'') != ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



/********************************************************************************************

	 	Coverage Product Mapping
	 	
********************************************************************************************/	


/*****************************************************************************
	Product Mapping - Product 5
******************************************************************************/	

SET @varLogMsg = 'Coverage Product Mapping - Product 5'

UPDATE	DO
SET 	Product = 	'0016',
		Earnings = cast(cast(PSV.Salary1Value/52 as decimal(18,2)) as varchar),					
		EarningsPeriod = 'WK ',
		PolicyEligibilityGroupClass = '001'
FROM	DataOutTCSCoverage DO
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '5'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************
	Product Mapping - Product 6 (AdditionalInformation has BAFF ClassID)
******************************************************************************/	
SET @varLogMsg = 'Coverage Product Mapping - Product 6'

UPDATE	DO
SET 	Product 	= '0015',
		Earnings 	= cast(cast(PSV.Salary1Value/12 as decimal(18,2)) as varchar),					
		EarningsPeriod = 'MO ',
		PolicyEligibilityGroupClass = CASE WHEN EL.[EmployerKey] = '2'
										THEN
											CASE WHEN DO.[AdditionalInformation] = '05' 
												THEN '002'
												ELSE '001'
											END
										END
FROM	DataOutTCSCoverage DO
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN camEmployersLocation EL
			ON EL.EmployersLocationID = P.EmployersLocationID			
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '6'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	
/*****************************************************************************
	Product Mapping - Product 68
******************************************************************************/	
SET @varLogMsg = 'Coverage Product Mapping - Product 68'

UPDATE	DO
SET 	Product 	= '0038',
		Earnings 	= '00000000',					
		EarningsPeriod = 'MO ',
		PolicyEligibilityGroupClass = '003'
FROM	DataOutTCSCoverage DO
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '68'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	
	
/*****************************************************************************
	Division Mapping for Class 01 
	(AdditionalInformation has BAFF ClassID)
******************************************************************************/

SET @varLogMsg = 'Division Mapping for Class 01'

UPDATE	DO
SET 	Division = 	'0006'
FROM	DataOutTCSCoverage DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '01'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************
	EmployeePostTaxContribution for BAFF Class 01 and Product 68
	(AdditionalInformation has BAFF ClassID)
******************************************************************************/

SET @varLogMsg = 'EmployeePostTaxContribution for BAFF Class 01 and Product 68'

UPDATE	DO
SET 	EmployeePostTaxContribution = 	'000000'
FROM	DataOutTCSCoverage DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '01'
AND		DO.[ProductBAFFCode] = '68'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	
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
