create procedure stage.sp_Interface_BAFF_Demo_Load_SOM	
	(
		@intEmployersID 	as int,
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Census inbound data.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				02/09/2006

History:	Thuy Bui				02/09/2006		Created from a copy of sp_Interface_BAFF_Census_Load_SOM
	
			Richard W Collins		04/10/2006		TD #1229, Update ISD 
													Employees going from Termination to Retirement - Null out Term date
			
			Thuy Bui/Gopala			04/13/2006		Add ability to process only changed data
			
			Thuy Bui				04/14/2006		TD #1239, SOM -  H01 Interface update - New class added and LOA status removed
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE	@dteMaxDate				smalldatetime

DECLARE	@varAllowTerms			varchar(255)

DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	
	SET @intEmployersID = 	86		
	SET @intJobsID = 		838
*/

SET NOCOUNT ON

SELECT @varSPName = OBJECT_NAME(@@PROCID)




/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
EXEC sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 12
		GOTO 	ERRORHANDLER
	END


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


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 14
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 15
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Dates mapping
************************************************************/
--	Active --> Active
/*************************************************************************
		HireDate			No Change
		AdjustedHireDate	No Change
		ClassDate			If class changes – update with file date
		LocationChangeDate	If location changes – update with file date
		AddressChangeDate	If Address changes – update with file date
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
		ClassDate			If Class changed – update with status eff date in file.
							If Status eff date in file is null – update with file date
		LocationChangeDate	If location changes – update with file date
		AddressChangeDate	If Address changes – update with file date
		LOA Start Date		Update with Status Eff date in file 
							If Status Eff date in file is null – update with file date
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
		ClassDate			If Class changed – update with status eff date in file.
							If Status eff date in file is null – update with file date
		LocationChangeDate	If location changes – update with file date
		AddressChangeDate	If Address changes – update with file date
		TerminationDate		Update with Status Eff date in file 
							If Status Eff date in file is null – update with file date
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
		ClassDate			If Class changed – update with status eff date in file.
							If Status eff date in file is null – update with file date
		LocationChangeDate	If location changes – update with file date
		AddressChangeDate	If Address changes – update with file date
		DeathDate			Update with Status Eff date in file 
							If Status Eff date in file is null – update with file date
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
		ClassDate			If Class changed – update with status eff date in file.
							If Status eff date in file is null – update with file date
		LocationChangeDate	If location changes – update with file date
		AddressChangeDate	If Address changes – update with file date
		RetirementDate		Update with Status Eff date in file 
							If Status Eff date in file is null – update with file date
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
		ClassDate					If Class changed – update with status eff date in file.
									If Status eff date in file is null – update with file date
		LocationChangeDate			If location changes – update with file date
		AddressChangeDate			If Address changes – update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date. 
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
		ClassDate					If Class changed – update with status eff date in file.
									If Status eff date in file is null – update with file date
		LocationChangeDate			If location changes – update with file date
		AddressChangeDate			If Address changes – update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		TerminationDate				Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date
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
		ClassDate					If Class changed – update with status eff date in file.
									If Status eff date in file is null – update with file date
		LocationChangeDate			If location changes – update with file date
		AddressChangeDate			If Address changes – update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		DeathDate					Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date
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
		ClassDate					If Class changed – update with status eff date in file.
									If Status eff date in file is null – update with file date
		LocationChangeDate			If location changes – update with file date
		AddressChangeDate			If Address changes – update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date. 
									If Status Eff Date in file is less than LOA start date in Campus, 
									then update with LOA start date from Campus
		RetirementDate				Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date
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
		ClassDate					If Class changed – update with status eff date in file.
									If Status eff date in file is null – update with file date
		LocationChangeDate			If location changes – update with file date
		AddressChangeDate			If Address changes – update with file date
		LeaveOfAbsenceReturnDate	Update with Status Eff date in file 
									If Status Eff date in file is null – update with file date. 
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
							then update with status eff date in file.  If status eff date in file is null – 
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
							If Employment Date  in file is null – update with file date
		LocationChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null – update with file date
		AddressChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null – update with file date
		TerminationDate		Set to null
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	
			CASE
				WHEN Convert(varchar,Cast(DI.[EmploymentDate] as datetime),101) = Convert(varchar,PC.[HireDate],101)
					THEN 
						CASE
							WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
							ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
						END
				ELSE CONVERT(varchar,cast(DI.[EmploymentDate] as datetime),101)
			END,
		[AdjustedHireDate]			=	Convert(varchar,PC.[AdjustedHireDate],101),
		[ClassDate]					=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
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
		Not allowed – error record out, Edit check REQUIRED!
*************************************************************************/


--	Term	-->		Death
/*************************************************************************
		DeathDate	Update with Status Eff date in file 
					If Status Eff date in file is null – error record out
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
						If Status Eff date in file is null – update with file date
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
							If Employment Date  in file is null – update with file date
		LocationChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null – update with file date
		AddressChangeDate	Update with Employment Date  in file 
							If Employment Date  in file is null – update with file date
		TerminationDate		Set to null
*************************************************************************/
UPDATE	E
SET		[HireDate]					=	
			CASE
				WHEN Convert(varchar,Cast(DI.[EmploymentDate] as datetime),101) = Convert(varchar,PC.[HireDate],101)
					THEN 
						CASE
							WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
							ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
						END
				ELSE CONVERT(varchar,cast(DI.[EmploymentDate] as datetime),101)
			END,
		[AdjustedHireDate]			=	Convert(varchar,PC.[AdjustedHireDate],101),
		[ClassDate]					=	
			CASE
				WHEN DI.[StatusEffDate] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[StatusEffDate] AS datetime), 101)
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
		Not allowed – error record out, Edit check REQUIRED! Is this done?
*************************************************************************/


--	Retirement --> Retirement
/*************************************************************************
		RetirementDate		If status eff date in file is different than term date in Campus, 
							then update with status eff date in file.
							If status eff date in file is null – do not update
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
						If Status Eff date in file is null – error record out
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
		Not allowed – error record out
*************************************************************************/


/*************************************************************************
		If class changes to or from 50 – update with file date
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
		If class changes to or from 55 – update with status effective date from file. 
		If Status eff date in file is null – update with file date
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
EDIT CHECKS
*************************************************************************/
--2/25/2003 -CCR - Paramatarized the Exclusion of Terms
EXEC sp_mapGetDBRegValue 				@intEmployersID, @intJobsID, 'AllowTermsToBeLoaded',  	@varAllowTerms OUTPUT
IF (@varAllowTerms IS NULL OR @varAllowTerms = '0')
	EXEC	sp_ec_TermStatusOnCensus	@intEmployersID, @intJobsID


EXEC sp_EditCheck_BAFF					@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 16
		GOTO 	ERRORHANDLER
	END


EXEC [dbo].[sp_ec_employee_dead_in_campus]
		@intJobsId 			= @intJobsID,
		@varTableName 		= 'BAFFInEmployees',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null,
		@intPrintSQLOnly 	= 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 17
		GOTO 	ERRORHANDLER
	END


EXEC [dbo].[sp_ec_employee_status]
		@intJobsId 			= @intJobsID,
		@varTableName 		= 'BAFFInEmployees',
		@varErrorType 		= Null,
		@intInternalReview 	= Null,
		@intExternalReview 	= Null,
		@intPrintSQLOnly 	= 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 18
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID


-- Clean out the table first
-- TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP		@intEmployersID, @intJobsID, 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC		@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'ProductsID', 'OptionsID', 'SSN', 'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM		@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInDependents', 'SSN', 'EmployeeSSN'
EXEC sp_ec_EC_no_EM		@intEmployersID, @intJobsID, 'BAFFInEmployees', 'BAFFInEmployeeCoverage', 'SSN'

EXEC sp_br_TaxFlag 		@intEmployersID, @intJobsID

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'CoverageLevelsID', '0'

-- Update CoverageLevelsID field with '0' if it is null
-- EXEC sp_br_SetFieldValueToDefaultValue 		@intEmployersID, @intJobsID, 'BAFFInPendingEmployeeCoverage', 'CoverageLevelsID', '0'


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID
exec sp_populate_PremiumPayment				@intEmployersID, @intJobsID
exec sp_populate_EOI						@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 19
		GOTO 	ERRORHANDLER
	END


EXEC sp_update_MapperData					@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 20
		GOTO 	ERRORHANDLER
	END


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
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 	THEN 'Error getting mapJob Pref Information'
			WHEN 3 	THEN 'Error getting the Log Log ID'
			WHEN 4 	THEN 'Error Deleting the Error Table'
			WHEN 5 	THEN 'Error getting the Linked Server Information'
			WHEN 6 	THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 	THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 	THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 	THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 12 THEN 'Error sp_get_BAFF_Standard_Tables'
			WHEN 13 THEN 'Error sp_br_Detect_Demographic_Change_Info_SOM'
			WHEN 14 THEN 'Error sp_DATAIN_SOM_Demo_Load'
			WHEN 15 THEN 'Error sp_conversion_BAFF'
			WHEN 16 THEN 'Error sp_EditCheck_BAFF'
			WHEN 17 THEN 'Error sp_ec_employee_dead_in_campus'
			WHEN 18 THEN 'Error sp_ec_employee_status'
			WHEN 19 THEN 'Error POPULATE MAPPER TABLES'
			WHEN 20 THEN 'Error sp_update_MapperData'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
