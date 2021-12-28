CREATE PROCEDURE stage.sp_Update_Mapper_Data_Belcan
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

Authors	:	Hung Bui		Created		01/28/2003

History:	Hung Bui		Modified	04/25/2003
										5.0
			Thuy Bui		Modified	06/25/2004
										ClassDate bug. We should use the original data from ArchiveBAFFINEmployees.
			Thuy Bui		11/11/2005	TD #484
										Belcan H01: Class date for rehire
										Removed 		For employees without class changes, 
														class date will be set to class date in Campus database.
														This is actually also done in the object.
										because it was overwrite the class date incorrectly.	
			
			Anthony Bowman	02/25/2011	Added logic to add Initial User Name								

Notes:		

			6.2.3	BenefitAmerica will set the class date as follows:
			o	For new hires and rehires, the class date will be set to the hire date in the file.
			o	For class changes, the class date will be set to the class date in the file and the record will be rejected if class date is null.
			o	For employees without class changes, class date will be set to class date in Campus database.

Sample:

exec 	sp_Update_Mapper_Data_Belcan 26, 268
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 268
*/

/******************************************************************
		For new hires and rehires, the class date will be set 
		to the hire date in the file.
*******************************************************************/
/*
TNB 20040625 CODECHANGE
This is already being done by sp_Update_MapperData

UPDATE	PM
SET		[ClassDate] = [HireDate]
FROM	Persons50 AS PM
WHERE	PM.[mapJobsID] = @intJobsID
AND		PM.[CampusPersonsID] IS NULL
AND		PM.[ClassDate] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
*/

UPDATE	PM
SET		[ClassDate] = PM.[HireDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
			PM.[eePersonStatusID] = 14 AND						-- Rehires
			PC.[eePersonStatusID] != 14
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		For class changes, 
		the class date will be set to the class date in the file 
		and the record will be rejected if class date is null.
*******************************************************************/
DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	BI.[RecordID], 'BAFFInEmployees'
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus 			AS PC	ON 	PC.[mapJobsID] 	= PM.[mapJobsID]
													AND	PC.[PersonsID] 	= PM.[CampusPersonsID]
		-- INNER JOIN BAFFInEmployees AS BI
		INNER JOIN ArchiveBAFFInEmployees 	AS BI	ON 	BI.[mapJobsID] 	= PM.[mapJobsID]
													AND BI.[SSN] 		= PM.[SSN]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
			PM.[eeClassID] != PC.[eeClassID] AND				-- Class Change
			BI.[ClassDate] IS NULL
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
		EXEC sp_map_InsertError @intJobsID, 'Class_Change_But_Class_Date_Is_Null', @intRecordID, 'ClassDate', @varTableName
    END
    
    FETCH NEXT FROM Csr INTO @intRecordID, @varTableName
    
END

CLOSE Csr

DEALLOCATE Csr


DELETE	PM
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
		INNER JOIN ArchiveBAFFInEmployees AS BI
			ON BI.[SSN] = PM.[SSN]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
		PM.[eeClassID] != PC.[eeClassID] AND				-- Class Change
		PM.[ClassDate] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		For employees without class changes, 
		class date will be set to class date in Campus database.
		This is actually also done in the object.
*******************************************************************/
/*
UPDATE	PM
SET		[ClassDate] = PC.[ClassDate]
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC
			ON PC.[PersonsID] = PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] = @intJobsID
AND		(
			PM.[eeClassID] = PC.[eeClassID]						-- Class did not change
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END
*/

/******************************************************************                  
  Set InitialUserName                
*******************************************************************/      
UPDATE P  
SET InitialUserName = P.UserName  
FROM Persons50 P  
WHERE P.UserName IS NOT NULL AND P.InitialUserName IS NULL 

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Class Date for New Hires'
			WHEN 2 THEN 'Error There was a Problem Updating Class Date for Rehires'
			WHEN 3 THEN 'Error There was a Problem Deleting Class_Change_But_Class_Date_Is_Null records'
			WHEN 4 THEN 'Error There was a Problem Updating Class Date'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
