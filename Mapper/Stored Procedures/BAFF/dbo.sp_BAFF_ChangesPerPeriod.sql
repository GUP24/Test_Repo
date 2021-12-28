CREATE PROCEDURE Stage.sp_BAFF_ChangesPerPeriod
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@intForABRA		as int = 1
								)

AS


/******************************************************************
Purpose :	This Proc will Delete Records that have not changed within a specified period of time

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		8/13/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intValue		int
DECLARE	@varDate		varchar(5)
DECLARE	@varReturn		varchar(50)
DECLARE	@dteForSP		datetime
DECLARE	@varBP			varchar(50)
DECLARE	@intBP			int

DECLARE	@intFileLoadLogID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 17
	SET @intJobsID 				= 222
*/

--Get the File Load Log
SELECT	TOP 1 @intFileLoadLogID = mapFileLoadLogID
FROM	DataOutBAFFEmployees
WHERE	mapJobsID = @intJobsID


--GET THE DATE THAT WILL BE USED FOR THE CHANGES
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ChangesGreaterThanWeeks', @varReturn OUTPUT
IF	@varReturn IS NOT NULL
	BEGIN
	IF	ISNUMERIC(@varReturn) = 1 
		SET	@dteForSP = DATEADD(ww,CAST(@varReturn as int) *-1,GetDate())
	END

IF	@varReturn IS NULL	
	BEGIN
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ChangesGreaterThanDays', @varReturn OUTPUT
	IF	@varReturn IS NOT NULL
		BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(d,CAST(@varReturn as int) *-1,GetDate())
		END
	END
	
IF @varReturn IS NULL
	BEGIN
	exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ChangesGreaterThanMonths', @varReturn OUTPUT
	IF	@varReturn IS NOT NULL
		BEGIN
		IF	ISNUMERIC(@varReturn) = 1
			SET	@dteForSP = DATEADD(m,CAST(@varReturn as int) *-1,GetDate())
		END		
	END

--Check to see if we should leave BP Records
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ChangesLeaveBPRecords', @varBP OUTPUT
IF		@varBP IS NOT NULL
		BEGIN
		IF	ISNUMERIC(@varBP) = 1
			SET @intBP = CAST(@varBP as varchar)
		END
		

IF @varReturn IS NULL
	BEGIN
	SET		@intError = 2
	GOTO 	ERRORHANDLER
	END


/*******************************************
**		Start the Delete       *************
*******************************************/
IF @intForABRA = 1
	BEGIN

		DELETE 
		FROM 	DataOutBAFFSalaryIllustration 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFCOBCoverage 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFEmployeePendingCoverage 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFDependentAdditionalInfo 
		WHERE 	mapJobsID = @intJobsID
		
		IF	@intBP != 1
			BEGIN
				DELETE 
				FROM 	DataOutBAFFBeneficiaryCoveragePercents 
				WHERE 	mapJobsID = @intJobsID
			END
			
		DELETE 
		FROM 	DataOutBAFFOrgField 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFCOBCoverageAssignment 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFEmployeeAdditionalInformation 
		WHERE 	mapJobsID = @intJobsID
		
		DELETE 
		FROM 	DataOutBAFFNextYearSalaries 
		WHERE 	mapJobsID = @intJobsID
	
	END


DELETE
FROM	DataOutBAFFBeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID
AND		CAST(DataChangeDate as datetime) < @dteForSP



DELETE	DC
FROM 	DataOutBAFFDependentCoverage DC
WHERE	DC.mapJobsID = @intJobsID
AND		CAST(DC.DataChangeDate as datetime) < @dteForSP
/*
DELETE	DC
FROM 	DataOutBAFFDependentCoverage DC
		LEFT JOIN DataOutBAFFBeneficiaryCoveragePercents BP ON DC.MapperID = BP.MapperID
															AND DC.mapJobsID = BP.mapJobsID
WHERE	DC.mapJobsID = @intJobsID
AND		CAST(DC.DataChangeDate as datetime) < @dteForSP
AND		BP.MapperID IS NULL
*/


DELETE	D
FROM	DataOutBAFFDependents D
		LEFT JOIN DataOutBAFFDependentCoverage DC ON D.MapperID = DC.MapperID
												AND D.mapJobsID = DC.mapJobsID
		LEFT JOIN DataOutBAFFBeneficiaryCoveragePercents BP ON D.MapperID = BP.MapperID
															AND D.mapJobsID = BP.mapJobsID
WHERE	D.mapJobsID = @intJobsID
AND		CAST(D.DataChangeDate as datetime) < @dteForSP
AND		DC.MapperID IS NULL
AND		BP.MapperID IS NULL


DELETE	CP
FROM	DataOutBAFFEmployeePendingCoverage CP
		LEFT JOIN DataOutBAFFDependentCoverage DC ON CP.MapperID = DC.PersonsMapperID
											AND CP.ProductsID = DC.ProductsID
											AND CP.mapJobsID = DC.mapJobsID
WHERE	CP.mapJobsID = @intJobsID
AND		CAST(CP.DataChangeDate as datetime) < @dteForSP
AND		DC.PersonsMapperID IS NULL


DELETE	EC
FROM	DataOutBAFFEmployeeCoverage EC
		LEFT JOIN DataOutBAFFDependentCoverage DC ON EC.MapperID = DC.PersonsMapperID
											AND EC.ProductsID = DC.ProductsID
											AND EC.mapJobsID = DC.mapJobsID
WHERE	EC.mapJobsID = @intJobsID
AND		CAST(EC.DataChangeDate as datetime) < @dteForSP
AND		DC.PersonsMapperID IS NULL


DELETE	E
FROM	DataOutBAFFEmployees E
		LEFT JOIN DataOutBAFFEmployeeCoverage DC ON E.MapperID = DC.PersonsMapperID
												AND E.mapJobsID = DC.mapJobsID
WHERE	E.mapJobsID = @intJobsID
AND		CAST(E.DataChangeDate as datetime) < @dteForSP
AND		DC.PersonsMapperID IS NULL
		

DELETE	
FROM	DataOutBAFFOrgField
WHERE	mapJobsID = @intJobsID
AND		CAST(DataChangeDate as datetime) < @dteForSP


/*******************************************
**		Update the Trailer       ***********
*******************************************/
exec sp_BAFF_Update_Trailer_40	@intEmployersID, @intJobsID, @intFileLoadLogID




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
DBA.StagetoDBO
GO