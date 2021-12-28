CREATE PROCEDURE stage.sp_populate_Salary_Illustration
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@intDemo		as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will populate the Mapper's Salary Illustration table with data in the BAFF's
			table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		07/17/2002	

History:	Hung Bui		07/17/2002	Created

			R. Collins		08/23/2005	Modified
			Replaced TRUNC. with DELETE FROM

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET	@intEmployersID = $
SET	@intJobsID = $

exec 	sp_populate_Salary_Illustration @intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @iAudiltID	int

SET @iAudiltID = -99

SET @intDemo = ISNULL(@intDemo, 0)

-- Clean out old data
DELETE FROM PersonSalaryIllustration45

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


IF @intDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO PersonSalaryIllustration45

		SELECT	SI.[mapEmployersID] AS mapEmployersID,
				SI.[mapJobsID] AS mapJobsID,
				SI.[mapFileLoadLogID] AS mapFileLoadLogID,
				e.[RecordID] AS PersonsID,
				Null AS CampusPersonsID,
				ce.[EmployersID] AS EmployersID,
				SI.[WithHoldingStateCode] AS WithHoldingStateCode,
				CAST(ISNULL(SI.[StateMaritalStatusID], '0') AS int) AS StateMaritalStatusID,
				CAST(ISNULL(SI.[GrossAnnualPay], '0') AS float) AS GrossAnnualPay,
				CAST(ISNULL(SI.[LocalTaxPercent], '0') AS float) AS LocalTaxPercent,
				CAST(ISNULL(SI.[LocalTaxDollarAmount], '0') AS float) AS LocalTaxDollarAmount,
				CAST(ISNULL(SI.[FederalExemptions], '0') AS smallint) AS FederalExemptions,
				CAST(ISNULL(SI.[StateExemptions], '0') AS smallint) AS StateExemptions,
				CAST(ISNULL(SI.[OtherDeductions], '0') AS float) AS OtherDeductions,
				CAST(ISNULL(SI.[BenefitBankAmount], '0') AS float) AS BenefitBankAmount,
				CAST(ISNULL(SI.[FicaMedicareFlag], '0') AS tinyint) AS FicaMedicareFlag,
				CAST(ISNULL(SI.[FederalMaritalStatusID], '0') AS int) AS FederalMaritalStatusID,
				CAST(ISNULL(SI.[GrossPayPerPayPeriod], '0') AS float) AS GrossPayPeriodSalary,
				CAST(ISNULL(SI.[StateExceptions], '0') AS float) AS StateExceptions,
				CAST(ISNULL(SI.[StateExceptions1], '0') AS float) AS StateExceptions1,
				CAST(ISNULL(SI.[StateExceptions2], '0') AS float) AS StateExceptions2,
				CAST(ISNULL(SI.[StateExceptions3], '0') AS float) AS StateExceptions3,
				e.[EmployerKey] AS EmployerKey,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInEmployees AS e
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN DataInBAFFSalaryIllustration AS SI
					ON SI.SSN = e.SSN

		WHERE	e.mapEmployersID = @intEmployersID
		AND		e.mapJobsID = @intJobsID
		AND		(e.ErrorFlag IS NULL)
		AND		(SI.ErrorFlag IS NULL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the PersonSalaryIllustration45 Tables.'
			WHEN 2 THEN 'Error There was a Problem inserting records into PersonSalaryIllustration45 Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
