CREATE PROCEDURE stage.sp_Update_Mapper_Data_BO_Don_Davis
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		Created		03/21/2003	
			Hung Bui		Modified	04/25/2003
										5.0
History:	

Notes:		Do not load coverage records for employee w/ termination status (1)

Sample:

exec 		sp_Update_Mapper_Data_BO_Don_Davis 55, 360
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 55
	SET @intJobsID 				= 360
*/

DECLARE Csr CURSOR FOR

SELECT 	BEC.[RecordID], 'BAFFInEmployeeCoverage'
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
		INNER JOIN BAFFInEmployeeCoverage AS BEC
			ON BEC.[SSN] = PM.[SSN]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
		PM.[eePersonStatusID] IN (1, 6, 13, 15, 16) OR
		PC.[eePersonStatusID] IN (1, 6, 13, 15, 16)
		)

DECLARE
    @intRecordID	int,
    @varTableName	varchar(255)

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @intRecordID, @varTableName

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
		EXEC sp_map_InsertError @intJobsID, 'sp_ec_CoverageWithTermStatusOnCensus', @intRecordID, 'PersonStatusID', @varTableName
    END
    
    FETCH NEXT FROM Csr INTO @intRecordID, @varTableName
    
END

CLOSE Csr

DEALLOCATE Csr


DELETE	EC
FROM	PersonCoverage50 AS EC
		INNER JOIN Persons50 AS PM
			ON PM.[PersonsID] = EC.[PersonsID]
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
		PM.[eePersonStatusID] IN (1, 6, 13, 15, 16) OR
		PC.[eePersonStatusID] IN (1, 6, 13, 15, 16) 
		)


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
			WHEN 1 THEN 'Error There was a Problem Deleting coverage of terminated employees.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
