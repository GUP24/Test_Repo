CREATE PROCEDURE stage.sp_DATAOUT_Northside_C11_SBS_COBRA_New
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideQCDSubscriber table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		10/02/2002
			Thuy Bui	08/19/2004	Modified code to not using coverage table
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 248
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Clean out data from DataOut Tables
TRUNCATE TABLE DataOutNorthsideC11COBRANewSubscriber
TRUNCATE TABLE DataOutNorthsideC11COBRANewDependent


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRANewSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[eeGenderID],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[HireDate],
		[DateOfBirth],
		[ErrorFlag],
		[ActionFlag]
		)

		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                               	-- [mapEmployersID]
				P.[mapJobsID],                                                    	-- [mapJobsID]
				P.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
				-- [RecordID],                                                     	-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                              			-- [PersonsMapperID]
				Null,																-- [DependentsMapperID]
				P.[MapperID],                                              			-- [MapperID]
				Null,                                                   			-- [RecordType]
				P.[SSN],                                                          	-- [SSN]
				P.[LastName],                                                     	-- [LastName]
				P.[FirstName],                                                    	-- [FirstName]
				P.[MiddleName],                                                   	-- [MiddleName]
				CAST(P.[eeGenderID] AS varchar),                                    -- [eeGenderID]
				P.[Address],                                                      	-- [Address]
				P.[Address2],                                                     	-- [Address2]
				P.[City],                                                         	-- [City]
				P.[State],                                                        	-- [State]
				P.[Zip],                                                          	-- [Zip]
				CAST(P.[HireDate] AS varchar),                                      -- [HireDate]
				CAST(P.[DateOfBirth] AS varchar),                                   -- [DateOfBirth]
				Null,                                                   			-- [ErrorFlag]
				Null	                                                   			-- [ActionFlag]

		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				/*
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				*/
		WHERE 	P.mapJobsID = @intJobsID
		AND		CEL.LocationFlag = 0												-- Excluding test locations
		/*
		AND		(
					CAST(PROD.[COBRA_Flag] AS int) = 1 								-- 1	==	COBRA products
				)
		*/
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END
	
	
/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutNorthsideC11COBRANewDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[eeGenderID],
		[SSN],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[DateOfBirth],
		[eeDependentRelationID],
		[ErrorFlag],
		[ActionFlag]
		)

		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                               	-- [mapEmployersID]
				P.[mapJobsID],                                                    	-- [mapJobsID]
				P.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
				-- [RecordID],                                                     	-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                              			-- [PersonsMapperID]
				D.[MapperID],                                           			-- [DependentsMapperID]
				D.[MapperID],                                              			-- [MapperID]
				Null,		                                                    	-- [RecordType]
				P.[SSN],		                                                  	-- [EmployeeSSN]
				D.[LastName],                                                     	-- [LastName]
				D.[FirstName],                                                    	-- [FirstName]
				D.[MiddleName],                                                   	-- [MiddleName]
				D.[eeGenderID],                                                   	-- [eeGenderID]
				D.[SSN],                                                          	-- [SSN]
				D.[Address],                                                      	-- [Address]
				D.[Address2],                                                     	-- [Address2]
				D.[City],                                                         	-- [City]
				D.[State],                                                        	-- [State]
				D.[Zip],                                                          	-- [Zip]
				D.[DateOfBirth],                                                  	-- [DateOfBirth]
				D.[eeDependentRelationID],                                        	-- [eeDependentRelationID]
				Null,		                                                    	-- [ErrorFlag]
				Null																-- [ActionFlag]
		
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				/*
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				*/
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				/*
				INNER JOIN DependentCoverage45 AS DC
					ON 	DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
				*/
		WHERE 	P.mapJobsID = @intJobsID
		AND		CEL.LocationFlag = 0												-- Excluding test locations
		/*
		AND		(
					CAST(PROD.[COBRA_Flag] AS int) = 1 								-- 1	==	COBRA products
				)
		*/
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideC11COBRANewSubscriber Extract'
			WHEN 2 THEN 'Error There was a Problem performing the DataOutNorthsideC11COBRANewDependent Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
