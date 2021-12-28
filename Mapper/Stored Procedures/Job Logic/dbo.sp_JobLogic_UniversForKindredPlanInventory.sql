CREATE PROCEDURE [STAGE].[sp_JobLogic_UniversForKindredPlanInventory]
(
	@intJobID 	as int
)
AS

/******************************************************************
Purpose :	This Proc will create a temp table for the Kindred 
			Plan Inventory
Inputs  :   None		
Returns :   None
Authors	:	Jeremy Gannaway		03/19/2012		QC# 156601
History	:				
Notes	:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSql			varchar(8000)

SET @varSql = 'IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''dbo.Job@intJobsID'') AND type in (N''U''))
DROP TABLE dbo.Job@intJobsID

CREATE TABLE dbo.Job@intJobsID (
    [Account #] nvarchar(10),
    [Account Name] nvarchar(60),
    [Division] nvarchar(8),
    [Section Code] nvarchar(4),
    [Employee Name] nvarchar(60),
    [Primary Insured] nvarchar(60),
    [SSN] nvarchar(20),
    [Employee ID] nvarchar(20),
    [Age at Issue] nvarchar(3),
    [Insured Date of Birth] datetime,
    [Gender] nvarchar(1),
    [Relationship Code] nvarchar(1),
    [Product Name] nvarchar(20),
    [Enhancer Plan Type] nvarchar(3),
    [Policy #] nvarchar(32),
    [Bill Form] nvarchar(6),
    [Payroll Frequency] nvarchar(10),
    [Bill Premium] numeric(9,2),
    [Monthly Mode Prem Amount] numeric(9,2),
    [Standard Dating Rule] nvarchar(1),
    [Policy Effective Date] datetime,
    [Policy Status] nvarchar(21),
    [Base Benefit Amount] numeric(10,2),
    [Accidental Death Coverage] nvarchar(1),
    [Living Benefit Coverage] nvarchar(1),
    [20 Year Term Coverage] nvarchar(1),
    [Long Term Care Coverage] nvarchar(1),
    [Long Term Care Benefit] numeric(10,2),
    [Disability Income Coverage] nvarchar(1),
    [Disability Income Benefit] numeric(10,2),
    [Automatic Increase Coverage] nvarchar(1),
    [Charity Coverage] nvarchar(1),
    [Smoker Indicator] nvarchar(4),
    [Child Coverage] nvarchar(1),
    [Child Term Benefit] numeric(10,2),
    [Spouse Coverage] nvarchar(1),
    [Spouse Term Benefit] numeric(10,2),
    [Waiver of Premium Coverage] nvarchar(1),
    [Employee Cancer Coverage] nvarchar(1),
    [Employee Cancer Benefit] numeric(10,2),
    [Spouse Cancer Coverage] nvarchar(1),
    [Spouse Cancer Benefit] numeric(10,2),
    [Child Cancer Coverage] nvarchar(1),
    [Child Cancer Benefit] numeric(10,2),
    [Health Screening Coverage] nvarchar(1),
    [Mammogram Coverage] nvarchar(1),
    [First Occurrence Coverage] nvarchar(1),
    [Specified Disease Coverage] nvarchar(1),
    [Specified Disease Benefit] numeric(10,2),
    [Pre-Existing Coverage] nvarchar(13),
    [Disability Select] nvarchar(1),
    [Disability 24 Hour Coverage] nvarchar(1),
    [Mental Illness Coverage] nvarchar(1),
    [Sickness EP] nvarchar(3),
    [Accident EP] nvarchar(3),
    [Sickness BP] nvarchar(3),
    [Accident BP] nvarchar(3),
    [Income Recov. Off Job Coverage] nvarchar(1),
    [Income Recov. 24 Hour Coverage] nvarchar(1),
    [Additional Sickness Coverage] nvarchar(1),
    [Tot Disability Spouse Coverage] nvarchar(1),
    [Hospital & Ambulance Coverage] nvarchar(1),
    [Specified Injury Coverage] nvarchar(1),
    [Accident Select] nvarchar(1),
    [Accident Off-Job Coverage] nvarchar(1),
    [Accident 24 Hour Coverage] nvarchar(1),
    [Hospital Confinement Coverage] nvarchar(1),
    [Accident Expense Coverage] nvarchar(1),
    [Emergency Care Coverage] nvarchar(1),
    [MED Sup Diagnostic Coverage] nvarchar(1),
    [Address Line 1] nvarchar(40),
    [Address Line 2] nvarchar(40),
    [City] nvarchar(30),
    [State] nvarchar(2),
    [ZIP] nvarchar(5),
    [ZIP+4] nvarchar(4),
    [Business Type] nvarchar(3),
	[Chronic Care Coverage] nvarchar(5),
	[Chronic Care Benefit] numeric(10,2)
)'

SET @varSql = REPLACE(@varSQL, '@intJobsID', CONVERT(varchar, @intJobID))
EXEC (@varSql)

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
go
dba.stagetodbo
go
