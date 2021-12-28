CREATE PROCEDURE stage.sp_JobLogic_BAFF_Demo_Load_SOM	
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
Purpose :	This Proc will perform standard Inbound Interface logic for BAFF Demo files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Thuy Bui			06/29/2006

History:	Thuy Bui			07/31/2006	TD #1545
											SOM - Custom script to update OrgFields and OrgDates after H01 is loaded
										
			Richard W Collins	05/07/2007	TD #1600
											SOM - New LOA process
											
			Gopala				06/08/2007	TD #2357
											No updates for OrgFields 1 thru 8. 
											
			Richard W Collins	07/06/2007	TD #2409 (BAEDI) and ITG #58326
											Fix for marking LOAReturnDate in carSOMLOAProcess 
											prior to an actual Return from LOA
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 86
	SET 	@intJobsID 			= 838
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_BAFF_Demo_Load_SOM]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
										@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@varJobKeyValue			varchar(255)

/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 86
	SET 	@intJobsID 			= 838
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_BAFF_Demo_Load_SOM'


/*************************************************************************
		Null non-dates from Status Effective Date
*************************************************************************/										
UPDATE	DI
SET		[STATUSEFFDATE] = NULL
FROM	DataInStateofMichiganEM DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		ISDATE([STATUSEFFDATE]) = 0


/*************************************************************************
		Process only changed data since last time
*************************************************************************/
IF @intTrackChanges > 0
	BEGIN
		EXEC [dbo].[sp_br_Detect_Demographic_Change_Info_SOM]
			@intEmployersID 		=	@intEmployersID, 
			@intJobsID 				=	@intJobsID,
			@vcTableName			=	'DataInStateofMichiganEM'


		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 13
				GOTO 	ERRORHANDLER
			END
	END


/*************************************************************************
		Transfer data from DataInStateofMichiganEM to BAFFInEmployees
*************************************************************************/
EXEC sp_DATAIN_SOM_Demo_Load			@intEmployersID, 
										@intJobsID,
										@intLogLoadID


/*************************************************************************
	REGISTRY KEY:	DeleteDuplicatePPCCampus
	
	Delete Duplicated records from PendingPersCoverageCampus
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DeleteDuplicatePPCCampus', @varJobKeyValue OUTPUT

IF ISNULL(@varJobKeyValue,'0') = '1' 
	BEGIN
		
		EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records	@intEmployersID, 
																@intJobsID								
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Delete Duplicate Pending Coverage Records from PendingPersCoverageCampus', 1, -1, @@ERROR
	END


/**********************************************************************************************************
							BAFF 5.0 SECTION
**********************************************************************************************************/
/*************************************************************************
	Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)
*************************************************************************/									
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)', 1, -1, @@ERROR


/*************************************************************************
	Consolidate Pending Coverages for EOI
*************************************************************************/
EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID, @intJobsID

									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Consolidate Pending Coverages for EOI', 1, -1, @@ERROR
	
/* TD #2357 OrgField update not required
UPDATE	BI
SET		[OrgField3ID]	=	
			CASE
				WHEN OPT.[EmployerKey] = '11' THEN '3'
				WHEN OPT.[EmployerKey] = '10' THEN '4'
				WHEN OPT.[EmployerKey] = '99' THEN '99'
				ELSE '1'
			END,
		[OrgField4ID]	=
			CASE
				WHEN CP.[Volume] >= 10000 THEN CAST((CP.[Volume] / 1000) AS int)
				ELSE '1'
			END
FROM	BAFFInEmployees AS BI
		INNER JOIN PersonsCampus AS P							ON	P.[mapJobsID]		=	BI.[mapJobsID]
																AND	P.[SSN]				=	BI.[SSN]
		INNER JOIN camClasses AS C								ON	C.[EmployersID]		=	P.[EmployersID]
																AND	C.[eeClassID]		=	P.[eeClassID]
																AND	C.[EmployerKey]		=	'1'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP		ON	CP.[mapJobsID]		=	P.[mapJobsID]
																AND	CP.[EmployersID]	=	P.[EmployersID]
																AND	CP.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD							ON	PROD.[EmployersID]	=	CP.[EmployersID]
																AND	PROD.[ProductsID]	=	CP.[ProductsID]
																AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT							ON	OPT.[EmployersID]	=	CP.[EmployersID]
																AND	OPT.[ProductsID]	=	CP.[ProductsID]
																AND	OPT.[OptionsID]		=	CP.[OptionsID]
WHERE	BI.[mapJobsID] 	= 	@intJobsID
AND		BI.[ClassID]	=	'55'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'OrgField3ID', 1, -1, @@ERROR
	

UPDATE	BI
SET		[OrgField5ID]	=	
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN '6'
				WHEN OPT.[EmployerKey] = '99' THEN '99'
				ELSE '1'
			END,
		[OrgField6ID]	=
			CASE
				WHEN CP.[Volume] >= 5000 THEN CAST((CP.[Volume] / 1000) AS int)
				ELSE '1'
			END
FROM	BAFFInEmployees AS BI
		INNER JOIN PersonsCampus AS P							ON	P.[mapJobsID]		=	BI.[mapJobsID]
																AND	P.[SSN]				=	BI.[SSN]
		INNER JOIN camClasses AS C								ON	C.[EmployersID]		=	P.[EmployersID]
																AND	C.[eeClassID]		=	P.[eeClassID]
																AND	C.[EmployerKey]		=	'1'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP		ON	CP.[mapJobsID]		=	P.[mapJobsID]
																AND	CP.[EmployersID]	=	P.[EmployersID]
																AND	CP.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD							ON	PROD.[EmployersID]	=	CP.[EmployersID]
																AND	PROD.[ProductsID]	=	CP.[ProductsID]
																AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT							ON	OPT.[EmployersID]	=	CP.[EmployersID]
																AND	OPT.[ProductsID]	=	CP.[ProductsID]
																AND	OPT.[OptionsID]		=	CP.[OptionsID]
WHERE	BI.[mapJobsID] 	= 	@intJobsID
AND		BI.[ClassID]	=	'55'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'OrgField5ID', 1, -1, @@ERROR
	

UPDATE	BI
SET		[OrgField7ID]	=	
			CASE
				WHEN OPT.[EmployerKey] = '1' THEN '7'
				WHEN OPT.[EmployerKey] = '99' THEN '99'
				ELSE '1'
			END,
		[OrgField8ID]	=
			CASE
				WHEN CP.[Volume] >= 2000 THEN CAST((CP.[Volume] / 1000) AS int)
				ELSE '1'
			END
FROM	BAFFInEmployees AS BI
		INNER JOIN PersonsCampus AS P							ON	P.[mapJobsID]		=	BI.[mapJobsID]
																AND	P.[SSN]				=	BI.[SSN]
		INNER JOIN camClasses AS C								ON	C.[EmployersID]		=	P.[EmployersID]
																AND	C.[eeClassID]		=	P.[eeClassID]
																AND	C.[EmployerKey]		=	'1'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP		ON	CP.[mapJobsID]		=	P.[mapJobsID]
																AND	CP.[EmployersID]	=	P.[EmployersID]
																AND	CP.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD							ON	PROD.[EmployersID]	=	CP.[EmployersID]
																AND	PROD.[ProductsID]	=	CP.[ProductsID]
																AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT							ON	OPT.[EmployersID]	=	CP.[EmployersID]
																AND	OPT.[ProductsID]	=	CP.[ProductsID]
																AND	OPT.[OptionsID]		=	CP.[OptionsID]
WHERE	BI.[mapJobsID] 	= 	@intJobsID
AND		BI.[ClassID]	=	'55'


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'OrgField7ID', 1, -1, @@ERROR
	
*/
/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************************************************
		Dates mapping
************************************************************/
--	Active --> Active
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If class changes - update with file date
		LocationChangeDate	If location changes - update with file date
		AddressChangeDate	If Address changes - update with file date
*************************************************************************/
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END			
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	E.[PersonStatusID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '14'


--	Active --> LOA
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If Class changed - update with status eff date in file.  
							If Status eff date in file is null - update with file date
		LocationChangeDate	If location changes - update with file date
		AddressChangeDate	If Address changes - update with file date
		LOA Start Date		Update with Status Eff date in file 
							If Status Eff date in file is null - update with file date
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	14
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '4'
*/


--	Active --> Term
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If Class changed - update with status eff date in file.  
							If Status eff date in file is null - update with file date
		LocationChangeDate	If location changes - update with file date
		AddressChangeDate	If Address changes - update with file date
		TerminationDate		Update with Status Eff date in file 
							If Status Eff date in file is null - update with file date
*************************************************************************/
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[TerminationDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	14
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '1'


--	Active --> Death
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If Class changed - update with status eff date in file.  
							If Status eff date in file is null - update with file date
		LocationChangeDate	If location changes - update with file date
		AddressChangeDate	If Address changes - update with file date
		DeathDate			Update with Status Eff date in file 
							If Status Eff date in file is null - update with file date
*************************************************************************/
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[DeathDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	14
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


--	Active --> Retirement
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If Class changed - update with status eff date in file.  
							If Status eff date in file is null - update with file date
		LocationChangeDate	If location changes - update with file date
		AddressChangeDate	If Address changes - update with file date
		RetirementDate		Update with Status Eff date in file 
							If Status Eff date in file is null - update with file date
*************************************************************************/
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[RetirementDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	14
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '3'


--	LOA	-->	Active
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate					If Class changed - update with status eff date in file.  
									If Status eff date in file is null - update with file date
		LocationChangeDate			If location changes - update with file date
		AddressChangeDate			If Address changes - update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate]	=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE 
					CASE
						WHEN CAST(DI.[STATUSEFFDATE] AS datetime) < CAST(PC.[LeaveofAbsenceDate] AS datetime)
							THEN CONVERT(varchar, CAST(PC.[LeaveofAbsenceDate] AS datetime), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '14'
*/


--	LOA	-->	Term
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate					If Class changed - update with status eff date in file.  
									If Status eff date in file is null - update with file date
		LocationChangeDate			If location changes - update with file date
		AddressChangeDate			If Address changes - update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		TerminationDate				Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate]	=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE 
					CASE
						WHEN CAST(DI.[STATUSEFFDATE] AS datetime) < CAST(PC.[LeaveofAbsenceDate] AS datetime)
							THEN CONVERT(varchar, CAST(PC.[LeaveofAbsenceDate] AS datetime), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
			END,
		[TerminationDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '1'
*/


--	LOA	-->	Death
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate					If Class changed - update with status eff date in file.  
									If Status eff date in file is null - update with file date
		LocationChangeDate			If location changes - update with file date
		AddressChangeDate			If Address changes - update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		DeathDate					Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate]	=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE 
					CASE
						WHEN CAST(DI.[STATUSEFFDATE] AS datetime) < CAST(PC.[LeaveofAbsenceDate] AS datetime)
							THEN CONVERT(varchar, CAST(PC.[LeaveofAbsenceDate] AS datetime), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
			END,
		[DeathDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'
*/


--	LOA	-->	Retirement
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate					If Class changed - update with status eff date in file.  
									If Status eff date in file is null - update with file date
		LocationChangeDate			If location changes - update with file date
		AddressChangeDate			If Address changes - update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		RetirementDate				Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate]	=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE 
					CASE
						WHEN CAST(DI.[STATUSEFFDATE] AS datetime) < CAST(PC.[LeaveofAbsenceDate] AS datetime)
							THEN CONVERT(varchar, CAST(PC.[LeaveofAbsenceDate] AS datetime), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
			END,
		[RetirementDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '3'
*/


--	LOA	-->	LOA
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate					If Class changed - update with status eff date in file.  
									If Status eff date in file is null - update with file date
		LocationChangeDate			If location changes - update with file date
		AddressChangeDate			If Address changes - update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null - update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
*************************************************************************/
/*
UPDATE	E
SET		[HireDate]			=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]	=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] = 	
			CASE
				WHEN PC.[eeClassID] != 	E.[ClassID] THEN 
					CASE
						WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
						ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
					END
				ELSE CONVERT(varchar, PC.[ClassDate], 101)
			END,
		[LocationChangeDate] = 	
			CASE
				WHEN PC.[EmployersLocationID] 	!= 	E.[EmployersLocationName] THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[LocationChangeDate], 101)
			END,	
		[AddressChangeDate] = 	
			CASE
				WHEN LEFT(PC.[Zip], 5) != 	LEFT(E.[Zip], 5) THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, PC.[AddressChangeDate], 101)
			END,
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate] 	= 	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101)
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '4'
*/


--	Term	-->		Term
-- RWC Modified to correct [LeaveofAbsenceDate]	= CONVERT(varchar, PC.[AddressChangeDate], 101)
-- It is now [LeaveofAbsenceDate]	= CONVERT(varchar, PC.[LeaveofAbsenceDate], 101)
/*************************************************************************
		STATUSEFFDATE, 
		TerminationDate		If status eff date in file is different than term date in Campus, 
							then update with status eff date in file.  If status eff date in file is null - 
							do not update
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate] 				= 	CONVERT(varchar, PC.[ClassDate], 101),
		[LocationChangeDate] 		= 	CONVERT(varchar, PC.[LocationChangeDate], 101),
		[AddressChangeDate] 		= 	CONVERT(varchar, PC.[AddressChangeDate], 101),
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate]	=	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101),
		[TerminationDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, CAST(PC.[TerminationDate] AS datetime), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	1
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '1'


--	Term	-->		Active
-- Modified by RWC per ISD update #2006.13
/*************************************************************************
		HireDate			Update with Employment date in file if Different than Campus Hire Date
							If  Employment date in file = Campus Hire Date then use StatusEffDate
							IF StatusEffDate is NULL update with file date
		AdjustedHireDate	No Change
		ClassDate			Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		LocationChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		AddressChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		TerminationDate		Set to null
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	
			CASE
				WHEN ISDATE(DI.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)
			END,
		[AdjustedHireDate]			=	Convert(varchar,PC.[AdjustedHireDate],101),
		[ClassDate]					=	
			CASE
				WHEN ISDATE(DI.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)
			END,
		[LocationChangeDate]		=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
			END,		
		[AddressChangeDate]		=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
			END,		
		[TerminationDate] 			= 	NULL
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	1
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '14'


--	Term	-->		LOA
/*************************************************************************
		Not allowed - error record out, Edit check REQUIRED!
*************************************************************************/


--	Term	-->		Death
/*************************************************************************
		DeathDate	Update with Status Eff date in file 
					If Status Eff date in file is null - error record out
						Edit check will take care of null DeathDate
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate]					=	CONVERT(varchar, PC.[ClassDate], 101),
		[LocationChangeDate]		=	CONVERT(varchar, PC.[LocationChangeDate], 101),
		[AddressChangeDate]			=	CONVERT(varchar, PC.[AddressChangeDate], 101),
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate]	=	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101),
		[TerminationDate]			=	CONVERT(varchar, PC.[TerminationDate], 101),
		[RetirementDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[DeathDate] 				= 	CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	1
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


--	Term	-->		Retirement
/*************************************************************************
		RetirementDate	Update with Status Eff date in file 
						If Status Eff date in file is null - update with file date
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate]					=	CONVERT(varchar, PC.[ClassDate], 101),
		[LocationChangeDate]		=	CONVERT(varchar, PC.[LocationChangeDate], 101),
		[AddressChangeDate]			=	CONVERT(varchar, PC.[AddressChangeDate], 101),
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate]	=	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101),
		-- TD #1229, Null term date
		[TerminationDate]			=	NULL,
		[RetirementDate] 			= 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	1
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '3'


--	Retirement	-->		Active
-- Modified by RWC per ISD update #2006.13
/*************************************************************************
		HireDate			Update with Employment date in file if Different than Campus Hire Date
							If  Employment date in file = Campus Hire Date then use StatusEffDate
							IF StatusEffDate is NULL update with file date
		AdjustedHireDate	No Change
		ClassDate			Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		LocationChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		AddressChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null - update with file date
		TerminationDate		Set to null
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	
			CASE
				WHEN ISDATE(DI.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)
			END,
		[AdjustedHireDate]			=	Convert(varchar,PC.[AdjustedHireDate],101),
		[ClassDate]					=	
			CASE
				WHEN ISDATE(DI.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)
			END,
		[LocationChangeDate]		=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
			END,		
		[AddressChangeDate]		=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
			END,		
		[TerminationDate] 			= 	NULL
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	3
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '14'


--	Retirement --> LOA
--	Retirement --> Term
/*************************************************************************
		Not allowed - error record out, Edit check REQUIRED! Is this done?
*************************************************************************/


--	Retirement --> Retirement
/*************************************************************************
		RetirementDate		If status eff date in file is different than term date in Campus, 
							then update with status eff date in file.  
							If status eff date in file is null - do not update
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate]					=	CONVERT(varchar, PC.[ClassDate], 101),
		[LocationChangeDate]		=	CONVERT(varchar, PC.[LocationChangeDate], 101),
		[AddressChangeDate]			=	CONVERT(varchar, PC.[AddressChangeDate], 101),
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate]	=	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101),
		[TerminationDate]			=	CONVERT(varchar, PC.[TerminationDate], 101),
		[RetirementDate] 				= 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, PC.[TerminationDate], 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	3
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '3'


--	Retirement --> Death
/*************************************************************************
		DeathDate		Update with Status Eff date in file 
						If Status Eff date in file is null - error record out
							Edit check will take care of null DeathDate
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	CONVERT(varchar, PC.[HireDate], 101),
		[AdjustedHireDate]			=	CONVERT(varchar, PC.[AdjustedHireDate], 101),
		[ClassDate]					=	CONVERT(varchar, PC.[ClassDate], 101),
		[LocationChangeDate]		=	CONVERT(varchar, PC.[LocationChangeDate], 101),
		[AddressChangeDate]			=	CONVERT(varchar, PC.[AddressChangeDate], 101),
		[LeaveofAbsenceDate]		=	CONVERT(varchar, PC.[LeaveofAbsenceDate], 101),
		[LeaveOfAbsenceReturnDate]	=	CONVERT(varchar, PC.[LeaveOfAbsenceReturnDate], 101),
		[TerminationDate]			=	CONVERT(varchar, PC.[TerminationDate], 101),
		[RetirementDate]			=	CONVERT(varchar, PC.[RetirementDate], 101),
		[DeathDate] 				= 	CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	3
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


--	Death --> Active
--	Death --> LOA
--	Death --> Retirement
--	Death --> Term
--	Death --> Death
/*************************************************************************
		Not allowed - error record out
*************************************************************************/


/*************************************************************************
		If class changes to or from 50 - update with file date
*************************************************************************/
UPDATE	E
SET		[ClassDate]		=	CONVERT(varchar, GETDATE(), 101)
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	PC.[mapJobsID]
													AND	PC.[SSN]			=	E.[SSN]
													AND	(
															(
																	PC.[eeClassID]	= 50
															AND		E.[ClassID] 	!= '50'
															) OR
															(
																	PC.[eeClassID]	!= 50
															AND		E.[ClassID] 	= '50'
															)
														)
WHERE	E.[mapJobsID] = @intJobsID


/*************************************************************************
		If class changes to or from 55 - update with status effective date from file. 
		If Status eff date in file is null - update with file date
*************************************************************************/
UPDATE	E
SET		[ClassDate]		=	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL OR ISDATE(DI.[STATUSEFFDATE]) = 0 THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	PC.[mapJobsID]
													AND	PC.[SSN]			=	E.[SSN]
													AND	(
															(
																	PC.[eeClassID]	= 55
															AND		E.[ClassID] 	!= '55'
															) OR
															(
																	PC.[eeClassID]	!= 55
															AND		E.[ClassID] 	= '55'
															)
														)
WHERE	E.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
		Default new hire ClassDate to HireDate
		-- Modified by RWC to use logic 
			Status from Term or Retirement to Active 
				Replaced Status from not Active to Active
*************************************************************************/
EXEC sp_mapGetDBRegValue 				@intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT

IF 	ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'
	BEGIN
		--	New Hire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				LEFT JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
		WHERE	E.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS Null


		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	IN	(1,3)
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
	END
	
	
	
	

/*************************************************************************

	NEW LOA PROCESS
	TD #1600
	
*************************************************************************/	

-- Consolidate Coverages into ConsolidatedPerCoverageCampus

DECLARE @dteRun as datetime
SET		@dteRun = dateadd(d,180,getdate())

EXEC sp_br_SOM_H01_Consolidate_Coverages @intJobsID, @dteRun

--CASE #1
--ACTIVE ---> LOA
--Status Effective Date < PendingPersCoverage
--No record in carSOMLOAProcess
	
-- DELETE ANY EXISTING RECORDS IN carSOMLOAProcess
-- BEFORE INSERTING NEW RECORD
DELETE	c
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	
			ON	DI.[mapJobsID]			=	E.[mapJobsID]
			AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN ArchiveDataInStateofMichiganEM AS ADI	
			ON	ADI.[mapJobsID]			=	DI.[mapJobsID]
			AND	ADI.[EMPLOYEEID]			=	DI.[EMPLOYEEID]
		INNER JOIN PersonsCampus AS PC	
			ON	PC.[mapJobsID]			=	PC.[mapJobsID]
			AND	PC.[SSN]				=	E.[SSN]
			AND	PC.[eePersonStatusID] 	= 	14
		INNER JOIN ConsolidatedPerCoverageCampus CPCC			
			ON	CPCC.[mapJobsID]			=	PC.[mapJobsID]
			AND	CPCC.[PersonsID]			=	PC.[PersonsID]
		INNER JOIN carSOMLOAProcess c
			ON	c.[PersonsID]			=	PC.[PersonsID]
			AND	c.[ProductsID]			=	CPCC.[ProductsID]
			AND c.[SentToESO]			=	0
WHERE	E.[mapJobsID] = @intJobsID
AND		DI.[EmpStatus] = 'EA'
AND 	CAST(ADI.[STATUSEFFDATE] as datetime) = CAST(DI.[STATUSEFFDATE] as datetime)
/*
AND	(	
	CAST(DI.[STATUSEFFDATE] as datetime) > CPCC.[CoverageBeginDate]
		OR 
	CAST(ADI.[STATUSEFFDATE] as datetime) = CAST(DI.[STATUSEFFDATE] as datetime)
	)
*/


IF @intTrackChanges > 0
BEGIN

	INSERT INTO carSOMLOAProcess (SSN, PersonsID, FirstName, LastName, PersonsCoverageID, ProductsID, ProductName, OptionsID, OptionName, Volume, LOAStartDate, LOAReturnDate, CoverageBeginDate, SentToESO, ApprovedFlag)
	SELECT	PC.SSN, PC.PersonsID, PC.FirstName, PC.LastName, CPCC.PersonsCoverageID, CPCC.ProductsID, PROD.PRoductName, CPCC.OptionsID, OPT.OptionName, CPCC.Volume, Cast(DI.[STATUSEFFDATE] as datetime), NULL, dbo.mapMaxDate(CPCC.[CoverageBeginDate],CPCC.[CoverageChangeDate]), 0 as SentToESO,CASE WHEN CPCC.[SourceTable] = 'PPC' THEN 0 ELSE 1 END as ApprovedFlag
	FROM	BAFFInEmployees AS E
			INNER JOIN DataInStateofMichiganEM AS DI	
				ON	DI.[mapJobsID]			=	E.[mapJobsID]
				AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
			INNER JOIN PersonsCampus AS PC	
				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
				AND	PC.[SSN]				=	E.[SSN]
				AND	PC.[eePersonStatusID] 	= 	14
			INNER JOIN ConsolidatedPerCoverageCampus CPCC
				ON	CPCC.[mapJobsID]			=	PC.[mapJobsID]
				AND	CPCC.[PersonsID]			=	PC.[PersonsID]
			INNER JOIN	camProducts PROD
				ON	PROD.[EmployersID]		=	PC.[EmployersID]
				AND PROD.[ProductsID]		=	CPCC.[ProductsID]
			INNER JOIN camOptions OPT
				ON 	OPT.[EmployersID]		=	PC.[EmployersID]
				AND	OPT.[ProductsID]		=	CPCC.[ProductsID]
				AND	OPT.[OptionsID]			=	CPCC.[OptionsID]
	WHERE	E.[mapJobsID] = @intJobsID
	AND		DI.[EmpStatus] = 'EA'
	AND		CAST(DI.[STATUSEFFDATE] as datetime) <= dbo.mapMaxDate(CPCC.[CoverageBeginDate],CPCC.[CoverageChangeDate])
	AND		DI.[ActionFlag] IS NOT NULL

END
ELSE
BEGIN

	INSERT INTO carSOMLOAProcess (SSN, PersonsID, FirstName, LastName, PersonsCoverageID, ProductsID, ProductName, OptionsID, OptionName, Volume, LOAStartDate, LOAReturnDate, CoverageBeginDate, SentToESO, ApprovedFlag)
	SELECT	PC.SSN, PC.PersonsID, PC.FirstName, PC.LastName, CPCC.PersonsCoverageID, CPCC.ProductsID, PROD.PRoductName, CPCC.OptionsID, OPT.OptionName, CPCC.Volume, Cast(DI.[STATUSEFFDATE] as datetime), NULL, dbo.mapMaxDate(CPCC.[CoverageBeginDate],CPCC.[CoverageChangeDate]), 0 as SentToESO,CASE WHEN CPCC.[SourceTable] = 'PPC' THEN 0 ELSE 1 END as ApprovedFlag
	FROM	BAFFInEmployees AS E
			INNER JOIN DataInStateofMichiganEM AS DI	
				ON	DI.[mapJobsID]			=	E.[mapJobsID]
				AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
			INNER JOIN PersonsCampus AS PC	
				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
				AND	PC.[SSN]				=	E.[SSN]
				AND	PC.[eePersonStatusID] 	= 	14
			INNER JOIN ConsolidatedPerCoverageCampus CPCC
				ON	CPCC.[mapJobsID]			=	PC.[mapJobsID]
				AND	CPCC.[PersonsID]			=	PC.[PersonsID]
			INNER JOIN	camProducts PROD
				ON	PROD.[EmployersID]		=	PC.[EmployersID]
				AND PROD.[ProductsID]		=	CPCC.[ProductsID]
			INNER JOIN camOptions OPT
				ON 	OPT.[EmployersID]		=	PC.[EmployersID]
				AND	OPT.[ProductsID]		=	CPCC.[ProductsID]
				AND	OPT.[OptionsID]			=	CPCC.[OptionsID]
	WHERE	E.[mapJobsID] = @intJobsID
	AND		DI.[EmpStatus] = 'EA'
	AND		CAST(DI.[STATUSEFFDATE] as datetime) <= dbo.mapMaxDate(CPCC.[CoverageBeginDate],CPCC.[CoverageChangeDate])


END


/*************************************************************************
	Populate LOA Return Date with Class date in the carSOMLOAProcess Table
*************************************************************************/
UPDATE	c
SET		[LOAReturnDate]		=	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL OR ISDATE(DI.[STATUSEFFDATE]) = 0 THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI
			ON	DI.[mapJobsID]		=	E.[mapJobsID]
			AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC		
			ON	PC.[mapJobsID]		=	PC.[mapJobsID]
			AND	PC.[SSN]			=	E.[SSN]
			AND	(
					(
							PC.[eeClassID]	= 55
					AND		E.[ClassID] 	= '1'
					-- TD #2409
					--AND		E.[ClassID] 	!= '55'
					)
					/*
					-- TD #2409
					-- Removed extra OR
					-- Should only mark Return from LOA when 
					-- Moving from 55 to 1
					OR
					(
							PC.[eeClassID]	!= 55
					AND		E.[ClassID] 	= '55'
					)*/
				)
		INNER JOIN carSOMLOAProcess c
			ON	c.[PersonsID]		=	PC.[PersonsID]
			AND c.[SentToESO]		=	0
WHERE	E.[mapJobsID] = @intJobsID



/*************************************************************************
	Error Records from carSOMLOAProcess tables when 
	Employee Status in position 471 (EMPSTATUS) of H01 equals one of the following:
	AQ, AR, CG, EB, GA, GB, GQ, IA
*************************************************************************/
UPDATE	c
SET		[ErrorFlag] = '1'
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	
			ON	DI.[mapJobsID]			=	E.[mapJobsID]
			AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC	
			ON	PC.[mapJobsID]			=	PC.[mapJobsID]
			AND	PC.[SSN]				=	E.[SSN]
		INNER JOIN ConsolidatedPerCoverageCampus CPCC			
			ON	CPCC.[mapJobsID]		=	PC.[mapJobsID]
			AND	CPCC.[PersonsID]		=	PC.[PersonsID]
		INNER JOIN carSOMLOAProcess c
			ON	c.[PersonsID]			=	PC.[PersonsID]
			AND	c.[ProductsID]			=	CPCC.[ProductsID]
			AND c.[SentToESO]			=	0
WHERE	E.[mapJobsID] = @intJobsID
AND		DI.[EmpStatus] in ('AQ', 'AR', 'CG', 'EB', 'GA', 'GB', 'GQ', 'IA')
AND		c.ErrorFlag IS NULL

/*************************************************************************
	Error Records from carSOMLOAProcess tables when 
	Employee Status in position 471 (EMPSTATUS) of H01 equals one of the following:
	AB, AC, or AE AND Annual Hours in position 241 < 750 hours.
*************************************************************************/
UPDATE	c
SET		[ErrorFlag] = '2'
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	
			ON	DI.[mapJobsID]			=	E.[mapJobsID]
			AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC	
			ON	PC.[mapJobsID]			=	PC.[mapJobsID]
			AND	PC.[SSN]				=	E.[SSN]
		INNER JOIN ConsolidatedPerCoverageCampus CPCC			
			ON	CPCC.[mapJobsID]		=	PC.[mapJobsID]
			AND	CPCC.[PersonsID]		=	PC.[PersonsID]
		INNER JOIN carSOMLOAProcess c
			ON	c.[PersonsID]			=	PC.[PersonsID]
			AND	c.[ProductsID]			=	CPCC.[ProductsID]
			AND c.[SentToESO]			=	0
WHERE	E.[mapJobsID] = @intJobsID
AND		DI.[EmpStatus] in ('AB', 'AC', 'AE')
AND		ISNUMERIC(DI.[ANNUALHOURS]) = 1
AND		Cast(DI.[ANNUALHOURS] as int) < 750
AND		c.ErrorFlag IS NULL



/*************************************************************************
EDIT CHECKS
*************************************************************************/
SET @varLogMsg = 'Edit Check BAFF'

EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


EXEC [dbo].[sp_ec_employee_dead_in_campus]
		@intJobsId 			= @intJobsID,
		@varTableName 		= 'BAFFInEmployees',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null,
		@intPrintSQLOnly 	= 0


EXEC [dbo].[sp_ec_employee_status]
		@intJobsId 			= @intJobsID,
		@varTableName 		= 'BAFFInEmployees',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null,
		@intPrintSQLOnly 	= 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'


SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear DataOrphanRecord Table',1	

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN




go
dba.stagetodbo
go
