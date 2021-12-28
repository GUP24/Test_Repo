CREATE PROCEDURE stage.sp_populate_BeneficiaryPercentage
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInBeneficiaryPercentage table
			to the BeneficiaryPercentage table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	Created		08/16/2001
			Hung Bui	Modified	05/09/2002
									Added code for 4.0
			Hung Bui	Modified	07/17/2002
									Clean up code for 4.5
			Hung Bui	Modified	03/13/2003
									Clean up code for 5.0
			Thuy Bui	Modified	09/17/2003
									Use DataChangeDate for AssignmentDate
			R. Collins	Modified	08/23/2005	
			Replaced TRUNC. with DELETE FROM
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= ???
	SET @intJobsID 				= ???
*/

SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)

BEGIN TRANSACTION Populate_BP_Trans

-- Clean out old data
DELETE FROM BeneficiaryCoveragePercents50

IF @@ERROR != 0
	BEGIN
		ROLLBACK TRANSACTION Populate_BP_Trans

		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END

IF @iDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO BeneficiaryCoveragePercents50

		SELECT	bp.mapEmployersID AS mapEmployersID,
				bp.mapJobsID AS mapJobsID,
				bp.mapFileLoadLogID AS mapFileLoadLogID,		
				e.RecordID AS PersonsID,
				Null AS CampusPersonsID,
				d.[DependentsID] AS DependentsID,
				Null AS CampusDependentsID,
				CAST(bp.ProductsID AS int),
				CE.[EmployersID] AS [EmployersID],
				CAST(bp.PrimaryFlag AS tinyint) AS [IsPrimary],
				CAST(ISNULL(bp.Percentage, 0) AS money) AS [Percentage],
				ISNULL(bp.[DataChangeDate], GETDATE()) AS [AssignmentDate],
				Null AS EmployerKey,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInBeneficiaryPercentage AS bp 
				INNER JOIN BAFFInDependents AS d ON d.Dependentsid = bp.Dependentsid
				INNER JOIN BAFFInEmployeeCoverage AS ec ON ec.SSN = d.EmployeeSSN
					AND ec.Productsid = bp.Productsid
					AND ec.Optionsid = bp.Optionsid
				INNER JOIN BAFFInEmployees AS e ON e.SSN = d.EmployeeSSN
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS varchar)

		WHERE	bp.mapEmployersID = @iEmpID
		AND		bp.mapJobsID = @iJobID
		AND		bp.ErrorFlag IS NULL

		ORDER BY	d.DependentsID


		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Populate_BP_Trans

				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END
	END
	
COMMIT TRANSACTION Populate_BP_Trans

RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot TRUNCATE BeneficiaryCoveragePercents50 table.'
			
			WHEN 2 THEN 'Cannot INSERT records into BeneficiaryCoveragePercents50 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN





















go
dba.stagetodbo
go
