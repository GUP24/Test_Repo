   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_Beneficiary_And_Pending_Covrg_Cnts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_Beneficiary_And_Pending_Covrg_Cnts]
GO



CREATE PROCEDURE [dbo].[map_Beneficiary_And_Pending_Covrg_Cnts]
								(	
									@intEmployersID		as int																
								)

AS


/******************************************************************
Purpose :	This Data Extract Procedure will:
				A) Select pending records with assignment date b/w run dates
				B) Select beneficiaries with assignment dates b/w run dates


Inputs  :   EmployersID
		
Returns :   None

Authors	:	Jason Carden		6/6/2005

History:	

Notes:		

Sample:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intNumPendingEnrollments	int
DECLARE	@intNumUsersMadeEnrollments 		int
DECLARE @intNumBeneficiaries	int
DECLARE	@intNumUsersUpdatingBeneficiaries 		int

/**** Test data  ******/
--declare @intEmployersID int
--set @intEmployersID = 68

/*******************************************************************************************************
	-- Get start date for data pull
*******************************************************************************************************/
declare @startDate datetime

set @startDate = dateadd(mm, -1, getdate())

/*******************************************************************************************************
 -- Select pending records
*******************************************************************************************************/
SELECT @intNumPendingEnrollments = COUNT(*) FROM apppersoncoverage
WHERE EmployersID = @intEmployersID
and assignmentdate between @startDate and getdate()

SELECT @intNumUsersMadeEnrollments = COUNT(*) FROM apppersoncoverage
WHERE EmployersID = @intEmployersID
and assignmentdate between @startDate and getdate()

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*******************************************************************************************************
 -- Select beneficiary records
*******************************************************************************************************/
SELECT @intNumBeneficiaries = COUNT(*) FROM BeneficiaryCoveragePercents
WHERE EmployersID = @intEmployersID
and assignmentdate between @startDate and getdate()

SELECT @intNumUsersUpdatingBeneficiaries = COUNT(*) FROM BeneficiaryCoveragePercents
WHERE EmployersID = @intEmployersID
and assignmentdate between @startDate and getdate()

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


SELECT	@intNumPendingEnrollments AS [No. Pending Enrollments],
		@intNumUsersMadeEnrollments AS [No. Users Made Enrollments],
		@intNumBeneficiaries AS [No. Beneficiaries],
		@intNumUsersUpdatingBeneficiaries AS [No. Users Updating Beneficiaries]
		--,@startDate -- print start date for test ONLY
RETURN
	
		
ERRORHANDLER:

	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID
	/**********************************************************************************************/
	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Selecting from AppPersonCoverage table'
			WHEN 2 THEN 'Error There was a Problem Selecting from BeneficiaryCoveragePercents table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

