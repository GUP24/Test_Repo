/******************************************************************************************
PROCEDURE NAME:	task_CVSSTDToEmployerPaid
AUTHOR:		Carlis Knight
DATE CREATED:	5/1/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.task_CVSSTDToEmployerPaid

AS

SET NOCOUNT ON

DECLARE @OptOutOption int, @EmployeePaidOption int, @EmployerPaidOption int,
		@EffectiveDate smalldatetime, @HireDate smalldatetime, @EmployerPaidDayOfMonth int

SELECT	@EffectiveDate = convert(varchar,getdate(),101), 
		@HireDate = dateadd(yyyy,-1,convert(varchar,dateadd(dd,-90,getdate()),101))

SELECT	@OptOutOption = IDValue
FROM	CampusTaskIDValue
WHERE	IDFieldName = 'OptOutOption'
		AND TaskID = 43

SELECT	@EmployeePaidOption = IDValue
FROM	CampusTaskIDValue
WHERE	IDFieldName = 'EmployeePaidOption'
		AND TaskID = 43

SELECT	@EmployerPaidOption = IDValue
FROM	CampusTaskIDValue
WHERE	IDFieldName = 'EmployerPaidOption'
		AND TaskID = 43

SELECT	@EmployerPaidDayOfMonth = IDValue
FROM	CampusTaskIDValue
WHERE	IDFieldName = 'EmployerPaidDayOfMonth'
		AND TaskID = 43

if (datepart(d, getdate()) = @EmployerPaidDayOfMonth)
	BEGIN
		-- Reject Pending EOI Records
		UPDATE	ppc
		SET		eeApprovalFlagID = 4, RejectionReason = 'Employer Paid coverage becoming active', AuditLogonID = -5
		FROM	PendingPersCoverage ppc
				INNER JOIN Persons p ON ppc.PersonsID = p.PersonsID
		WHERE	ppc.OptionsID IN (@EmployeePaidOption, @OptOutOption)
				AND p.HireDate <= @HireDate

		-- Reject Employee Paid and Opt Out AppPersonCoverage Records
		UPDATE	apc
		SET		eeApprovalFlagID = 4, RejectionReason = 'Employer Paid coverage becoming active', AuditLogonID = -5
		FROM	AppPersonCoverage apc
				INNER JOIN Persons p ON apc.PersonsID = p.PersonsID
		WHERE	apc.OptionsID IN (@EmployeePaidOption, @OptOutOption)
				AND p.HireDate <= @HireDate

		-- Update Employee Paid Coverage Records 
		UPDATE	pc
		SET		OptionsID = @EmployerPaidOption, PayPeriodCostPost = 0, MonthlyCostPost = 0, AuditLogonID = -5,
				CoverageCostChangeDate = @EffectiveDate, AssignmentDate = @EffectiveDate, CarrierTerminationDate = null,
				CoverageEndDate = null, EventDate = @EffectiveDate, ProdOptCovTerminationDate = null, TerminationAssignmentDate = null, 
				eeEventID = 67
		FROM	PersonCoverage pc
				INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		WHERE	pc.OptionsID = @EmployeePaidOption
				AND p.HireDate <= @HireDate
				AND eePersonStatusID IN (17,14,4)
				AND eeClassID IN (1,4,6,8,12,24,64,66)

		-- Update Opt Out Coverage Records 
		UPDATE	pc
		SET		OptionsID = @EmployerPaidOption, PayPeriodCostPost = 0, MonthlyCostPost = 0, AuditLogonID = -5,
				CoverageBeginDate = @EffectiveDate, CoverageChangeDate = @EffectiveDate, CoverageCostChangeDate = @EffectiveDate, 
				CarrierStartDate = @EffectiveDate, AssignmentDate = @EffectiveDate, CarrierTerminationDate = null, CoverageEndDate = null, 
				EventDate = @EffectiveDate, ProdOptCovTerminationDate = null, TerminationAssignmentDate = null, eeEventID = 67
		FROM	PersonCoverage pc
				INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		WHERE	pc.OptionsID = @OptOutOption
				AND p.HireDate <= @HireDate
				AND eePersonStatusID IN (17,14,4)
				AND eeClassID IN (1,4,6,8,12,24,64,66)

		-- Reject Next Year Pending EOI Records
		UPDATE	ppc
		SET		eeApprovalFlagID = 4, RejectionReason = 'Employer Paid coverage becoming active', AuditLogonID = -5
		FROM	NextYearPendingPersCoverage ppc
				INNER JOIN Persons p ON ppc.PersonsID = p.PersonsID
		WHERE	ppc.OptionsID IN (@EmployeePaidOption, @OptOutOption)
				AND p.HireDate <= @HireDate

		-- Update Next Year Employee Paid Coverage Records 
		UPDATE	pc
		SET		OptionsID = @EmployerPaidOption, PayPeriodCostPost = 0, MonthlyCostPost = 0, AuditLogonID = -5,
				CoverageCostChangeDate = @EffectiveDate, AssignmentDate = @EffectiveDate, CarrierTerminationDate = null,
				CoverageEndDate = null, EventDate = @EffectiveDate, ProdOptCovTerminationDate = null, TerminationAssignmentDate = null, 
				eeEventID = 67
		FROM	NextYearPersonCoverage pc
				INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		WHERE	pc.OptionsID = @EmployeePaidOption
				AND p.HireDate <= @HireDate
				AND eePersonStatusID IN (17,14,4)
				AND eeClassID IN (1,4,6,8,12,24,64,66)

		-- Update Next Year Opt Out Coverage Records 
		UPDATE	pc
		SET		OptionsID = @EmployerPaidOption, PayPeriodCostPost = 0, MonthlyCostPost = 0, AuditLogonID = -5,
				CoverageBeginDate = @EffectiveDate, CoverageChangeDate = @EffectiveDate, CoverageCostChangeDate = @EffectiveDate, 
				CarrierStartDate = @EffectiveDate, AssignmentDate = @EffectiveDate, CarrierTerminationDate = null, CoverageEndDate = null, 
				EventDate = @EffectiveDate, ProdOptCovTerminationDate = null, TerminationAssignmentDate = null, eeEventID = 67
		FROM	NextYearPersonCoverage pc
				INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		WHERE	pc.OptionsID = @OptOutOption
				AND p.HireDate <= @HireDate
				AND eePersonStatusID IN (17,14,4)
				AND eeClassID IN (1,4,6,8,12,24,64,66)
	END