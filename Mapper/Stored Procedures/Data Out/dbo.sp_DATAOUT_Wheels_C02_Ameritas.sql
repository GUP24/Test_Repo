create procedure stage.sp_DATAOUT_Wheels_C02_Ameritas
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
	SET @intJobsID 				= 313
*/

SET NOCOUNT ON

-- Delete the DataOutWheelsC06MetLife Tables
DELETE
FROM	DataOutWheelsC02AmeritasDental
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/

INSERT	INTO DataOutWheelsC02AmeritasDental(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[CreationDate],
	[GroupNumber],
	[PolicyNumber],
	[DivisionNumber],
	[ClassNumber],
	[DepartmentNumber],
	[SocialSecurityNumber],
	[EmployeeName],
	[AddressLine1],
	[AddressLine2],
	[City],
	[State],
	[ZipCode],
	[Gender],
	[DateOfBirth],
	[DateOfHire],
	[CoverageEffectiveDate],
	[CoverageTerminationDate],
	[CoverageType],
	[EELateEntrantIndicator],
	[DepLateEntrantIndicator],
	[COBRAIndicator],
	[Filler23],
	[FirstName],
	[LastName],
	[MiddleName],
	[ProductsID],
	[ProductEmployerKey],
	[OptionsID],
	[OptionEmployerKey],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
	--[RecordID],                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	GetDate(),                                                 -- [CreationDate]
	'010',                                                  -- [GroupNumber]
	'024337',                                                 -- [PolicyNumber]
	'00001',                                               -- [DivisionNumber]
	'01',                                                  -- [ClassNumber]
	'000000',                                             -- [DepartmentNumber]
	P.[SSN],                                         -- [SocialSecurityNumber]
	ISNULL(P.[LastName],'') + ',' + ISNULL(P.FirstName,'') + ' ' + SUBSTRING(ISNULL(P.MiddleName,''),1,1),                                                 -- [EmployeeName]
	P.[Address],                                                 -- [AddressLine1]
	P.[Address2],                                                 -- [AddressLine2]
	P.[City],                                                         -- [City]
	P.[State],                                                        -- [State]
	P.[Zip],                                                      -- [ZipCode]
	P.[eeGenderID],                                                       -- [Gender]
	P.[DateOfBirth],                                                  -- [DateOfBirth]
	P.[HireDate],                                                   -- [DateOfHire]
	PC.[CoverageBeginDate],                                        -- [CoverageEffectiveDate]
	PC.[CoverageEndDate],                                      -- [CoverageTerminationDate]
	PC.[eeCoverageLevelsID],                                                 -- [CoverageType]
	'N',--P.[EELateEntrantIndicator],                                       -- [EELateEntrantIndicator]
	'N',--P.[DepLateEntrantIndicator],                                      -- [DepLateEntrantIndicator]
	'N',                                               -- [COBRAIndicator]
	NULL,                                                     -- [Filler23]
	P.[FirstName],                                                    -- [FirstName]
	P.[LastName],                                                     -- [LastName]
	P.[MiddleName],                                                   -- [MiddleName]
	PC.[ProductsID],                                                   -- [ProductsID]
	PROD.[EmployerKey],                                           -- [ProductEmployerKey]
	PC.[OptionsID],                                                    -- [OptionsID]
	OPT.[EmployerKey],                                            -- [OptionEmployerKey]
	NULL,                                                    -- [ErrorFlag]
	NULL                                                   -- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN PersonCoverage45 AS PC	 	ON PC.PersonsID = P.PersonsID
			INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
													AND OPT.OptionsID = PC.OptionsID
	WHERE 	P.mapJobsID = @intJobsID
	AND		PROD.EmployerKey = '2'
	AND		OPT.EmployerKey = '1'
	)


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
