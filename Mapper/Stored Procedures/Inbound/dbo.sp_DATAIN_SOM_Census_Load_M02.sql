SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAIN_SOM_Census_Load_M02    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAIN_SOM_Census_Load_M02]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAIN_SOM_Census_Load_M02]
GO


CREATE PROCEDURE [dbo].[sp_DATAIN_SOM_Census_Load_M02]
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

Authors	:	Thuy Bui		02/08/2006

History:	

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 86
SET			@intJobsID 			= 836
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_SOM_Census_Load_M02 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	SET @intEmployersID = 	86
	SET @intJobsID = 		836
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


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


/************************************************************
		Connie Chang <cchang>, 1/25/2006:  
		For Terms, ReHire and LOAs on the M01 - use Status Eff Date(position 473-480) - 
		if there is no date on the file, then use the file load date.
		DataInStateofMichiganEM, STATUSEFFDATE
************************************************************/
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


--	Death
UPDATE	E
SET		[DeathDate] 	= 	
			CASE
				WHEN DI.[STATUSEFFDATE]	IS NULL THEN CONVERT(varchar, GETDATE(), 101)
				ELSE CONVERT(varchar, CAST(DI.[STATUSEFFDATE] AS datetime), 101) 
			END
FROM	BAFFInEmployees AS E
		INNER JOIN DataInStateofMichiganEM AS DI	ON	DI.[mapJobsID]		=	E.[mapJobsID]
													AND	DI.[EMPLOYEEID]		=	REPLACE(E.[SSN], '-', '')
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = '2'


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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
