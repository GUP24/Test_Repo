create procedure stage.sp_DATAIN_SOM_Demo_Load
	(	@intEmployersID 	as int,
		@intJobsID 			as int,
		@intLogLoadID		as int
	)
AS

/******************************************************************
Purpose :	This Proc will Load data to DataIn for Sprint Census Load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	Thuy Bui		03/16/2006

History:	Thuy Bui		04/19/2006	TD #1239, ClassID for 'EA' OrgField1ID moved from no change to 55

			Thuy Bui		08/01/2006	TD #1545, SOM - Custom script to update OrgFields and OrgDates after H01 is loaded
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 86
SET			@intJobsID 			= 838
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_SOM_Demo_Load 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	86
	SET @intJobsID = 		838
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


/************************************************************
		Delete	Employee Data from BAFFInEmployees
************************************************************/
DELETE 
FROM 	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert new Employee Data for BAFFInEmployees
************************************************************/
EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intLogLoadID, 1
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/************************************************************
		Business Rules
************************************************************/
-- 	SSN, 000158421
UPDATE	E
SET		[SSN] = LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID


-- Zip Code
UPDATE	E
SET		[Zip] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([Zip]))) >= 9 THEN	LEFT([Zip], 5)
				ELSE [Zip]
			END,
		[ZipExt] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([ZipExt]))) >= 9 THEN	RIGHT([ZipExt], 4)
				ELSE Null
			END
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID


--	Existing Employees
UPDATE	E
SET		[PersonStatusID] 	= 	
			CASE
				WHEN E.[OrgField1ID] IN ('CA', 'CB', 'CF', 'CH') THEN PC.[eePersonStatusID]
				ELSE C.[PersonStatusID]
			END,
		[ClassID]	=
			CASE
				-- WHEN E.[OrgField1ID] IN ('CA', 'CB', 'CF', 'CG', 'CH', 'EA', 'EB', 'GA', 'GB', 'GQ', 'IA') THEN PC.[eeClassID]
				WHEN E.[OrgField1ID] IN ('CA', 'CB', 'CF', 'CG', 'CH', 'EB', 'GA', 'GB', 'GQ', 'IA') THEN PC.[eeClassID]
				WHEN E.[ClassID] IN	(
										SELECT	DISTINCT
												ProcessLevelCode
										FROM	carSOMProcessLevelCode
									) THEN '50'
				ELSE 
					CASE
						WHEN E.[OrgField1ID] IN ('AB', 'AC', 'AE') AND CAST(DI.[NBRFTE] AS decimal(18, 2)) / 1000 * CAST(DI.[ANNUALHOURS] AS int) < 750 	THEN '50'
						WHEN E.[OrgField1ID] IN ('AB', 'AC', 'AE') AND CAST(DI.[NBRFTE] AS decimal(18, 2)) / 1000 * CAST(DI.[ANNUALHOURS] AS int) >= 750 	THEN '1'
						ELSE c.[ClassID]
					END
			END
FROM	BAFFInEmployees AS E
		INNER JOIN carSOMInboundMapping AS c		ON	c.[OrgField1ID]		=	E.[OrgField1ID]
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	E.[mapJobsID]
													AND	PC.[SSN]			=	E.[SSN]
WHERE	E.[mapJobsID] = @intJobsID


--	Inserted Employees
UPDATE	E
SET		[PersonStatusID] 	= 	C.[PersonStatusID],
		[ClassID]	=
			CASE
				WHEN E.[ClassID] IN	(
										SELECT	DISTINCT
												ProcessLevelCode
										FROM	carSOMProcessLevelCode
									) THEN '50'
				ELSE 
					CASE
						WHEN E.[OrgField1ID] IN ('AB', 'AC', 'AE') AND CAST(DI.[NBRFTE] AS decimal(18, 2)) / 1000 * CAST(DI.[ANNUALHOURS] AS int) < 750 	THEN '50'
						WHEN E.[OrgField1ID] IN ('AB', 'AC', 'AE') AND CAST(DI.[NBRFTE] AS decimal(18, 2)) / 1000 * CAST(DI.[ANNUALHOURS] AS int) >= 750 	THEN '1'
						ELSE c.[ClassID]
					END
			END
FROM	BAFFInEmployees AS E
		INNER JOIN carSOMInboundMapping AS c		ON	c.[OrgField1ID]		=	E.[OrgField1ID]
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		LEFT JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	E.[mapJobsID]
													AND	PC.[SSN]			=	E.[SSN]
WHERE	E.[mapJobsID] = @intJobsID
AND		PC.[SSN] IS NULL


/************************************************************
		Date Initialization is done in Dynamic Mapping and here
************************************************************/
--	Rehire
UPDATE	E
SET		[AdjustedHireDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE]	IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]		=	E.[mapJobsID]
													AND	PC.[SSN]			=	E.[SSN]
													AND	PC.[eePersonStatusID]	!=	14
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '14'


--	Terms
UPDATE	E
SET		[TerminationDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE]	IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '1'


--	Retirement
UPDATE	E
SET		[RetirementDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE]	IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '3'


--	LOA
UPDATE	E
SET		[LeaveofAbsenceDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE]	IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '4'


--	Death, If Person Status is changing to 2 then Use Status Eff Date(position 473-480) on file as date of death. 
UPDATE	E
SET		[DeathDate] 	= 	CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


/************************************************************
		When changing from LOA – 4 to Death – 2
		If status changes from LOA to Death and status effective date if present and greater than LOA Start Date, 
		use status effective date for LOA return date and death date.
		If status effective date is prior to LOA Start Date  or status effective date is null then error out the 
		record
		If Person Status is changing to 2 then Use Status Eff Date(position 473-480) on file as date of death. 
		If status effective date is null then error out the record.
			Edit check will err death record w/o DeathDate
************************************************************/
UPDATE	E
SET		[DeathDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NOT NULL AND 
						CAST(DI.[STATUSEFFDATE] AS datetime) > CAST(E.[LeaveofAbsenceDate] AS datetime)
					THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
				ELSE NULL	--	Edit check will err death record w/o DeathDate
			END,
		[LeaveOfAbsenceReturnDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NOT NULL AND 
						CAST(DI.[STATUSEFFDATE] AS datetime) > CAST(E.[LeaveofAbsenceDate] AS datetime)
					THEN CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
				ELSE NULL
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	4
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


/************************************************************
		New Hires & Rehires – use employment date 
			Done by Dynamic Mapping
		If only class changes – use file date for class date
		If status changes AND class changes – use status effective date for class date, 
			if status effective date is null - use file date
		If status changes AND class does NOT change – no update to class date because class is not changing
************************************************************/
--	If only class changes – use file date for class date
UPDATE	E
SET		[ClassDate] = 	CONVERT(varchar, GETDATE(), 101) 
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	= 	E.[PersonStatusID]
													AND	PC.[eeClassID] 			!= 	E.[ClassID]
WHERE	E.[mapJobsID] = @intJobsID


--	If status changes AND class changes – use status effective date for class date, 
--	if status effective date is null - use file date
UPDATE	E
SET		[ClassDate] = 	
			CASE
				WHEN DI.[STATUSEFFDATE] IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101)
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	!= 	E.[PersonStatusID]
													AND	PC.[eeClassID] 			!= 	E.[ClassID]
WHERE	E.[mapJobsID] = @intJobsID


--	If status changes AND class does NOT change – no update to class date because class is not changing
UPDATE	E
SET		[ClassDate] = 	CONVERT(varchar, CAST(PC.[ClassDate] AS datetime), 101)
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]			=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]			=	REPLACE(E.[SSN], '-', '')
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	PC.[mapJobsID]
													AND	PC.[SSN]				=	E.[SSN]
													AND	PC.[eePersonStatusID] 	!= 	E.[PersonStatusID]
													AND	PC.[eeClassID] 			= 	E.[ClassID]
WHERE	E.[mapJobsID] = @intJobsID


/************************************************************
		Delete	Employee Data from ArchiveBAFFInEmployees
************************************************************/
DELETE 
FROM 	ArchiveBAFFInEmployees
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/************************************************************
		Archive data to ArchiveBAFFInEmployees
************************************************************/
INSERT	INTO ArchiveBAFFInEmployees
SELECT	*
FROM 	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFFInEmployees Table.'
			WHEN 2 THEN 'Error There was a Problem Inserting data into the BAFFInEmployees Table.'
			WHEN 3 THEN 'Error There was a Problem Deleting the ArchiveBAFFInEmployees Table.'
			WHEN 4 THEN 'Error There was a Problem Inserting data into the ArchiveBAFFInEmployees Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
