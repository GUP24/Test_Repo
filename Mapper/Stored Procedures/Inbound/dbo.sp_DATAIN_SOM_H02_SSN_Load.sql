create procedure stage.sp_DATAIN_SOM_H02_SSN_Load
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

Authors	:	Thuy Bui		02/15/2006

History:	

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 86
SET			@intJobsID 			= 851
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_SOM_H02_SSN_Load 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	SET @intEmployersID = 	86
	SET @intJobsID = 		851
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


/************************************************************
		EmployeeNumber	==	Campus SSN
************************************************************/
--	Prepend field w/ zero
UPDATE	DI
SET		[EmployeeNumber] = RIGHT(REPLICATE('0', 9) + DI.[EmployeeNumber], 9)
FROM 	DataInSOMH02SSN AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[EmployeeNumber]))) < 9


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


--	Add dashes
UPDATE	DI
SET		[EmployeeNumber] 	= 	LEFT(DI.[EmployeeNumber], 3) + '-' +
								SUBSTRING(DI.[EmployeeNumber], 4, 2) + '-' +
								RIGHT(DI.[EmployeeNumber], 4)
FROM 	DataInSOMH02SSN AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DI.[EmployeeNumber]))) = 9


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/************************************************************
		Edit checks
************************************************************/
--	Nothing changed
UPDATE	DI
SET		[ErrorFlag] = 1
FROM 	DataInSOMH02SSN AS DI
		INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey] 	= 	CAST(@intEmployersID AS varchar)
		INNER JOIN PersonsCampus AS PC			ON	PC.[mapJobsID]		=	DI.[mapJobsID]
												AND PC.[EmployersID]	=	CE.[EmployersID]
												AND	PC.[SSN]			=	DI.[EmployeeNumber]
		INNER JOIN PersonInfoValueCampus AS PI	ON	PI.[mapJobsID]		=	PC.[mapJobsID]
												AND PI.[EmployersID]	=	PC.[EmployersID]
												AND PI.[PersonsID]		=	PC.[PersonsID]
												AND	ISNULL(PI.[InfoField2], '')	=	DI.[CorrectedSSN]
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[ErrorFlag] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


--	New records
UPDATE	DI
SET		[ErrorFlag] = 2
FROM 	DataInSOMH02SSN AS DI
		INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey] 	= 	CAST(@intEmployersID AS varchar)
		LEFT JOIN PersonsCampus AS PC			ON	PC.[mapJobsID]		=	DI.[mapJobsID]
												AND PC.[EmployersID]	=	CE.[EmployersID]
												AND	PC.[SSN]			=	DI.[EmployeeNumber]
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[ErrorFlag] IS NULL
AND		PC.[SSN] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


--	Purge the data for the load
DELETE
FROM	PersonInfoValue50
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END

-- Mark all 50 tables as processed
UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	Persons50 X
WHERE	X.[mapJobsID] = @intJobsID

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonSalaryValue50 X
WHERE	X.[mapJobsID] = @intJobsID

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonOrgValue50 X
WHERE	X.[mapJobsID] = @intJobsID

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonOrgDateValue50 X
WHERE	X.[mapJobsID] = @intJobsID

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonInfoValue50 X
WHERE	X.[mapJobsID] = @intJobsID



		
/************************************************************
		Insert the Data into  -- PersonInfoValue50 --
************************************************************/
INSERT	INTO PersonInfoValue50
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[PersonsID],
		[CampusPersonsID],
		[EmployersID],
		[InfoField1],
		[InfoField2],
		[InfoField3],
		[InfoField4],
		[InfoField5],
		[InfoField6],
		[InfoField7],
		[InfoField8],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ChangeFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				PC.[PersonsID],                                                    -- [PersonsID]
				PC.[PersonsID],                                              -- [CampusPersonsID]
				CE.[EmployersID],                                                  -- [EmployersID]
				PI.[InfoField1],                                                   -- [InfoField1]
				DI.[CorrectedSSN],                                                   -- [InfoField2]
				PI.[InfoField3],                                                   -- [InfoField3]
				PI.[InfoField4],                                                   -- [InfoField4]
				PI.[InfoField5],                                                   -- [InfoField5]
				PI.[InfoField6],                                                   -- [InfoField6]
				PI.[InfoField7],                                                   -- [InfoField7]
				PI.[InfoField8],                                                   -- [InfoField8]
				PI.[EmployerKey],                                                  -- [EmployerKey]
				GETDATE(),                                               -- [DataChangeDate]
				-99,                                                 -- [AuditLogonID]
				'S'                                                   -- [ChangeFlag]
		FROM 	DataInSOMH02SSN AS DI
				INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey] 	= 	CAST(@intEmployersID AS varchar)
				INNER JOIN PersonsCampus AS PC			ON	PC.[mapJobsID]		=	DI.[mapJobsID]
														AND PC.[EmployersID]	=	CE.[EmployersID]
														AND	PC.[SSN]			=	DI.[EmployeeNumber]
				INNER JOIN PersonInfoValueCampus AS PI	ON	PI.[mapJobsID]		=	PC.[mapJobsID]
														AND PI.[EmployersID]	=	PC.[EmployersID]
														AND PI.[PersonsID]		=	PC.[PersonsID]
														AND	ISNULL(PI.[InfoField2], '')	!=	DI.[CorrectedSSN]
		WHERE	DI.[mapJobsID] = @intJobsID
		AND		DI.[ErrorFlag] IS NULL
		)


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
			WHEN 1 THEN 'Error There was a Problem set zero prfix for EmployeeNumber.'
			WHEN 2 THEN 'Error There was a Problem Inserting dashes into EmployeeNumber.'
			WHEN 3 THEN 'Error There was a Problem w/ edit check Nothing changed.'
			WHEN 4 THEN 'Error There was a Problem w/ edit check New Record.'
			WHEN 5 THEN 'Error There was a Problem Deleting data from PersonInfoValue50 Table.'
			WHEN 6 THEN 'Error There was a Problem Inserting data into the PersonInfoValue50 Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
