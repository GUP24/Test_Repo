CREATE PROCEDURE stage.sp_TCS_JobLogic_Friedkin_T01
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
			from CVS-Caremark to Unum's Navilink system

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala							TD #3785	3/1/2010

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 1378
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_TCS_JobLogic_Friedkin_T01]		@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 1378
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/



SET NOCOUNT ON

SET @varStoredProc = 'sp_TCS_JobLogic_Friedkin_T01'

/*****************************************************************************
	State Worked - Fill in State if State Worked is NULL
******************************************************************************/	

SET @varLogMsg = 'State Worked Mapping'

UPDATE	DO
SET 	WorkStateProvince = DO.[ResidenceStateProvince]
FROM	DataOutTCSDemo DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[WorkStateProvince] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/********************************************************************************************
	 	Create STD Coverage Records
********************************************************************************************/	
SET @varLogMsg = 'Create STD Coverage Records'

INSERT INTO DataOutTCSCoverage (
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
--		RecordID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution,
		Filler14,
		ProductBAFFCode,
		OptionBAFFCode,
		CoverageLevelBAFFCode,
		AdditionalInformation,
		CampusProductsID,
		CampusOptionsID,
		CampuseeCoverageLevelsID,
		ProcessOrder,
		IncludeInFile,
		ArchiveData,
		ErrorFlag,
		ActionFlag
)
SELECT 
		DO.mapEmployersID,
		DO.mapJobsID,
		DO.mapFileLoadLogID,
--		DO.RecordID,
		DO.PersonsID,
		DO.SubscriberMapperID,
		DO.IsSubscriber,
		DO.PersonsMapperID,
		DO.DependentsMapperID,
		DO.MapperID,
		DO.RecordType,
		DO.CustomerNumber,
		DO.EmployeeID,
		DO.Product,
		DO.Policy,
		DO.Division,
		DO.PolicyEligibilityGroupClass,
		DO.Choice,
		CONVERT(varchar, P.LocationChangeDate, 101),
		DO.CoverageTerminationDate,
		DO.Earnings,
		DO.EarningsPeriod,
		DO.EmployeePostTaxContribution,
		DO.Filler14,
		'STD',
		DO.OptionBAFFCode,
		DO.CoverageLevelBAFFCode,
		DO.AdditionalInformation,
		DO.CampusProductsID,
		DO.CampusOptionsID,
		DO.CampuseeCoverageLevelsID,
		DO.ProcessOrder,
		DO.IncludeInFile,
		DO.ArchiveData,
		DO.ErrorFlag,
		DO.ActionFlag
FROM DataOutTCSCoverage DO 
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN DataOutTCSDemo DOD
			ON DOD.PersonsID = DO.PersonsID
			AND DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) > 365
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.AdditionalInformation NOT IN ('425','426','427')
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/********************************************************************************************

	 	Coverage Product Mapping
	 	
********************************************************************************************/	


/*****************************************************************************
	Product Mapping - Product LTD
******************************************************************************/	

SET @varLogMsg = 'Coverage Product Mapping - Product LTD'

UPDATE	DO
SET 	Product = 	'0038',
		Policy  =	'00221181',
		PolicyEligibilityGroupClass		=	CASE 
												WHEN PSV.Salary1Value >= 200000 THEN '001'
												ELSE '002'
											END,
		EffectiveDateofEmployeeCoverage	=	CASE
												WHEN P.HireDate < '1/1/2006' THEN CONVERT(varchar, '1/1/2006', 101)
												ELSE CONVERT(varchar, P.HireDate, 101)
											END,
		Earnings = cast(cast(PSV.Salary1Value/12 as decimal(18,2)) as varchar),
		EarningsPeriod = 'MO'
FROM	DataOutTCSCoverage DO
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = 'LTD'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************
	Product Mapping - Product STD
******************************************************************************/	

SET @varLogMsg = 'Coverage Product Mapping - Product STD'

UPDATE	DO
SET 	Product = 	'0469',
		Policy  =	'00221182',
		EffectiveDateofEmployeeCoverage	=	CASE
												WHEN DATEADD(year,1,cast(DOD.AdditionalInformation as smalldatetime)) < '1/1/2006' THEN CONVERT(varchar, '1/1/2006', 101)
												ELSE CONVERT(varchar, DATEADD(year,1,cast(DOD.AdditionalInformation as smalldatetime)), 101)
											END,
		Earnings = cast(cast(PSV.Salary1Value/52 as decimal(18,2)) as varchar),
		EarningsPeriod = 'WK'
FROM	DataOutTCSCoverage DO
		INNER JOIN DataOutTCSDemo DOD
			ON DOD.PersonsID = DO.PersonsID
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = 'STD'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*****************************************************************************
	PEG Mapping - Product STD
******************************************************************************/	

SET @varLogMsg = 'PEG Mapping - Product STD'

UPDATE	DO
SET 	
	PolicyEligibilityGroupClass = 
	CASE	WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 1 THEN '001'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 2 THEN '002'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 3 THEN '003'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 4 THEN '004'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 5 THEN '005'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 6 THEN '006'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 7 THEN '007'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 8 THEN '008'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 = 9 THEN '009'
			WHEN DATEDIFF(day,CAST(DOD.AdditionalInformation as smalldatetime), getdate()) / 365 > 9 THEN '010'
END
FROM	DataOutTCSCoverage DO
		INNER JOIN DataOutTCSDemo DOD
			ON DOD.PersonsID = DO.PersonsID
		INNER JOIN Persons66 P
			ON P.PersonsID = DO.PersonsID
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = DO.PersonsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = 'STD'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSCoverage',		'EffectiveDateofEmployeeCoverage',	101,  0  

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
