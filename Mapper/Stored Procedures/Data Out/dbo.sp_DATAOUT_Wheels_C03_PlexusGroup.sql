create procedure stage.sp_DATAOUT_Wheels_C03_PlexusGroup
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutWheelsC06MetLife table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Chris Richards	Created		12/5/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 314
*/

SET NOCOUNT ON

-- Delete the DataOutWheelsC03PlexusGroupFSA Tables
DELETE
FROM	DataOutWheelsC03PlexusGroupFSA
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutWheelsC03PlexusGroupFSA(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[GroupNumber],
	[SSN],
	[LastName],
	[FirstName],
	[Address1],
	[Address2],
	[City],
	[State],
	[Zip],
	[AnnualMedical],
	[AnnualDepend],
	[Annual106P],
	[AnnualTrans],
	[ProcessOrder],
	[ErrorFlag],
	[ActionFlag]
	)
	VALUES
	(
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	-1,                                             -- [mapFileLoadLogID]
	--[RecordID],                                                     -- [RecordID]
	0,                                                    -- [PersonsID]
	NULL,                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	NULL,                                                     -- [MapperID]
	'Group #',                                                  -- [GroupNumber]
	'SS #',                                                          -- [SSN]
	'Last Name',                                                     -- [LastName]
	'First Name',                                                    -- [FirstName]
	'Address 1',                                                     -- [Address1]
	'Address 2',                                                     -- [Address2]
	'City',                                                         -- [City]
	'State',                                                        -- [State]
	'Zip',                                                          -- [Zip]
	'Annual Medical',                                                -- [AnnualMedical]
	'AnnualDepend',                                                 -- [AnnualDepend]
	'Annual 106P',                                                   -- [Annual106P]
	'Annual Trans',                                                  -- [AnnualTrans]
	'A',                                                 -- [ProcessOrder]
	NULL,                                                    -- [ErrorFlag]
	NULL                                                   -- [ActionFlag]
	)


INSERT	INTO DataOutWheelsC03PlexusGroupFSA(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[GroupNumber],
	[SSN],
	[LastName],
	[FirstName],
	[Address1],
	[Address2],
	[City],
	[State],
	[Zip],
	[AnnualMedical],
	[AnnualDepend],
	[Annual106P],
	[AnnualTrans],
	[ProcessOrder],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	P.[mapEmployersID],                                               -- [mapEmployersID]
	P.[mapJobsID],                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	--[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	'Wheels, Inc.',                                                  -- [GroupNumber]
	P.[SSN],                                                          -- [SSN]
	P.[LastName],                                                     -- [LastName]
	P.[FirstName],                                                    -- [FirstName]
	P.[Address],                                                     -- [Address1]
	P.[Address2],                                                     -- [Address2]
	P.[City],                                                         -- [City]
	P.[State],                                                        -- [State]
	P.[Zip],                                                          -- [Zip]
	NULL,                                                -- [AnnualMedical]
	NULL,                                                 -- [AnnualDepend]
	NULL,                                                   -- [Annual106P]
	NULL,                                                  -- [AnnualTrans]
	'Z',                                                 -- [ProcessOrder]
	NULL,                                                    -- [ErrorFlag]
	NULL                                                   -- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN PersonCoverage45 AS PC	 	ON PC.PersonsID = P.PersonsID
			INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
													AND OPT.OptionsID = PC.OptionsID
	WHERE 	P.mapJobsID = @intJobsID
	AND		(
				(
					PROD.EmployerKey = '19'
				AND	OPT.OptOutFlag = 0
				)
			OR 	
				(
					PROD.EmployerKey = '20'
				AND	OPT.OptOutFlag = 0
				)
			)
	)


UPDATE	DO
SET		AnnualMedical = PC.Volume
FROM 	DataOutWheelsC03PlexusGroupFSA DO
			INNER JOIN Persons45 AS P				ON DO.PersonsID = P.PersonsID
			INNER JOIN PersonCoverage45 AS PC	 	ON PC.PersonsID = P.PersonsID
			INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
													AND OPT.OptionsID = PC.OptionsID
WHERE	PROD.EmployerKey = '19'
AND		OPT.EmployerKey = '1'

UPDATE	DO
SET		AnnualDepend = PC.Volume
FROM 	DataOutWheelsC03PlexusGroupFSA DO
			INNER JOIN Persons45 AS P				ON DO.PersonsID = P.PersonsID
			INNER JOIN PersonCoverage45 AS PC	 	ON PC.PersonsID = P.PersonsID
			INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
													AND OPT.OptionsID = PC.OptionsID
WHERE	PROD.EmployerKey = '20'
AND		OPT.EmployerKey = '1'



IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the Extract.'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
