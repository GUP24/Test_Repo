if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_I_Mapper_CoverageLockout]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_I_Mapper_CoverageLockout]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_I_Mapper_CoverageLockout]
	(
		@intEmployersID				int,
		@intProductsID				int,
		@intOptionsID				int,
		@intAuditLogonID			int = -91
	)
AS

/********************************************************************************
FOR:	MAPPER - Add coverage records for new hire Lockouts
		
CAMPUS VERSION: 7.52010
DATE CREATED:	[10/29/2007]
AUTHOR: 		[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION

________________________________________________________________________________

********************************************************************************/

/****************

EXEC Stp_I_Mapper_CoverageLockout 105, 1849, 7049, -91

*****************/

/*******************************

DECLARE @intEmployersID		as int
DECLARE @intProductsID 		as int
DECLARE @intOptionsID 		as int
DECLARE @intAuditLogonID 	as int

SET @intEmployersID			= 105
SET @intProductsID			= 1849
SET @intOptionsID 			= 7049
SET @intAuditLogonID 		= -91

*******************************/
SET NOCOUNT ON

CREATE TABLE #temp1
(
	[PersonsCoverageID] [int]  NULL ,
	[PersonsID] [int]  NULL ,
	[ProductsID] [int]  NULL ,
	[OptionsID] [int]  NULL ,
	[EmployersID] [int]  NULL ,
	[eeCoverageLevelsID] [int] NULL ,
	[CoverageBeginDate] [smalldatetime]  NULL ,
	[CoverageChangeDate] [smalldatetime]  NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CarrierStartDate] [smalldatetime] NULL ,
	[CarrierTerminationDate] [smalldatetime] NULL ,
	[ProdOptCovTerminationDate] [smalldatetime] NULL ,
	[CoverageCostChangeDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[eeElectionTypeID] [int]  NULL ,
	[eeEventID] [int]  NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[PCPName2] [varchar] (100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[EstPCP1Patient] [tinyint]  NULL ,
	[EstPCP2Patient] [tinyint]  NULL ,
	[AssignmentDate] [smalldatetime]  NULL ,
	[PayPeriodCostPre] [decimal](18, 2)  NULL ,
	[PayPeriodCostPost] [decimal](18, 2)  NULL ,
	[GoalAmount] [decimal](18, 2)  NULL ,
	[MonthlyCostPre] [decimal](18, 2)  NULL ,
	[MonthlyCostPost] [decimal](18, 2)  NULL ,
	[MonthlyPremium] [decimal](18, 2)  NULL ,
	[Volume] [decimal](18, 2)  NULL ,
	[EmployerKey] [varchar] (30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[Rate] [decimal](18, 4)  NULL ,
	[RatePer] [decimal](18, 2)  NULL ,
	[TaxFlag] [tinyint]  NULL ,
	[BillingCode] [varchar] (50) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[DataChangeDate] [datetime]  NULL ,
	[AuditLogonID] [int]  NULL ,
	[Credits] [decimal](18, 4) NULL ,
	[OriginalVolume] [decimal](18, 4) NULL ,
	[VolumeAge] [int] NULL ,
	[PaidThroughDate] [smalldatetime] NULL ,
	[ChangeComment] [varchar] (250) COLLATE SQL_Latin1_General_CP1_CI_AS NULL 
)


CREATE TABLE #temp2
(
	[PersonsCoverageID] [int]  NULL ,
	[PersonsID] [int]  NULL ,
	[ProductsID] [int]  NULL ,
	[OptionsID] [int]  NULL ,
	[EmployersID] [int]  NULL ,
	[eeCoverageLevelsID] [int] NULL ,
	[CoverageBeginDate] [smalldatetime]  NULL ,
	[CoverageChangeDate] [smalldatetime]  NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CarrierStartDate] [smalldatetime] NULL ,
	[CarrierTerminationDate] [smalldatetime] NULL ,
	[ProdOptCovTerminationDate] [smalldatetime] NULL ,
	[CoverageCostChangeDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[eeElectionTypeID] [int]  NULL ,
	[eeEventID] [int]  NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[PCPName2] [varchar] (100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[EstPCP1Patient] [tinyint]  NULL ,
	[EstPCP2Patient] [tinyint]  NULL ,
	[AssignmentDate] [smalldatetime]  NULL ,
	[PayPeriodCostPre] [decimal](18, 2)  NULL ,
	[PayPeriodCostPost] [decimal](18, 2)  NULL ,
	[GoalAmount] [decimal](18, 2)  NULL ,
	[MonthlyCostPre] [decimal](18, 2)  NULL ,
	[MonthlyCostPost] [decimal](18, 2)  NULL ,
	[MonthlyPremium] [decimal](18, 2)  NULL ,
	[Volume] [decimal](18, 2)  NULL ,
	[EmployerKey] [varchar] (30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[Rate] [decimal](18, 4)  NULL ,
	[RatePer] [decimal](18, 2)  NULL ,
	[TaxFlag] [tinyint]  NULL ,
	[BillingCode] [varchar] (50) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) COLLATE SQL_Latin1_General_CP1_CI_AS NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[DataChangeDate] [datetime]  NULL ,
	[AuditLogonID] [int]  NULL ,
	[Credits] [decimal](18, 4) NULL ,
	[OriginalVolume] [decimal](18, 4) NULL ,
	[VolumeAge] [int] NULL ,
	[PaidThroughDate] [smalldatetime] NULL ,
	[ChangeComment] [varchar] (250) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[HireDate] [datetime] NULL,
	[NewPersonsID] [int] NULL
)


INSERT INTO #temp1
SELECT 	top 1 * 
FROM	PersonCoverage
WHERE 	OptionsID	=	@intOptionsID

INSERT INTO #temp2
SELECT	t.*,
		p.hiredate,
		p.PersonsID as [NewPersonsID]
FROM	Persons p,#temp1 t 
WHERE	p.employersID=@intEmployersID
AND 	p.eepersonstatusID != 1
AND		p.personsID not in
		(
			SELECT 	personsID 
			FROM	Personcoverage 
			WHERE	productsID	=	@intProductsID
		)
AND		p.personsID	not in
		(
			SELECT 	personsID
			FROM 	AppPersonCoverage
			WHERE 	ProductsID	=	@intProductsID
		)

DECLARE @count int

SELECT	@count = count(*)
FROM	#temp2

IF(@count > 0)
BEGIN

	DECLARE @StartID int,@EndID int

	-- Get new IDs for each new coverage record
	EXEC stp_S_NewID 2,@count,0,@intProductsID,@intEmployersID	,0,0,-2,@StartID output,@EndID output

	DECLARE @PersonsID int, @newPCID int

	SET @newPCID = @startID

	DECLARE cCopyCoverage cursor for 
		SELECT NewPersonsID from #Temp2

	OPEN cCopyCoverage
	FETCH NEXT FROM cCopyCoverage into @PersonsID

	WHILE @@fetch_status = 0
		BEGIN
			UPDATE	#Temp2
			SET		PersonsCoverageID 		= @newPCID,
					AuditLogonID 			= -91,
					CoverageBeginDate 		= HireDate,
					CoverageChangeDate 		= HireDate,
					CoverageCostChangeDate 	= HireDate,
					ProductStartDate 		= HireDate,
					CarrierStartDate 		= HireDate,
					PersonsID 				= NewPersonsID
			WHERE	NewPersonsID	=	@PersonsID

			SET @newPCID = @newPCID + 1
			FETCH NEXT FROM cCopyCoverage into @PersonsID
		end
	CLOSE cCopyCoverage
	DEALLOCATE cCopyCoverage

	INSERT INTO PersonCoverage
	(
		PersonsCoverageID,
		PersonsID,
		ProductsID,
		OptionsID,
		EmployersID,
		eeCoverageLevelsID,
		CoverageBeginDate,
		CoverageChangeDate,
		CoverageEndDate,
		TerminationAssignmentDate,
		ProductStartDate,
		CarrierStartDate,
		CarrierTerminationDate,
		ProdOptCovTerminationDate,
		CoverageCostChangeDate,
		PseudoSSN,
		eeElectionTypeID,
		eeEventID,
		EventDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		AssignmentDate,
		PayPeriodCostPre,
		PayPeriodCostPost,
		GoalAmount,
		MonthlyCostPre,
		MonthlyCostPost,
		MonthlyPremium,
		Volume,
		EmployerKey,
		Rate,
		RatePer,
		TaxFlag,
		BillingCode,
		ReasonID,
		ReasonText,
		PriorCoverageMonth,
		DataChangeDate,
		AuditLogonID,
		Credits,
		OriginalVolume,
		VolumeAge,
		PaidThroughDate,
		ChangeComment
	)
	SELECT 
		PersonsCoverageID,
		PersonsID,
		ProductsID,
		OptionsID,
		EmployersID,
		eeCoverageLevelsID,
		CoverageBeginDate,
		CoverageChangeDate,
		CoverageEndDate,
		TerminationAssignmentDate,
		ProductStartDate,
		CarrierStartDate,
		CarrierTerminationDate,
		ProdOptCovTerminationDate,
		CoverageCostChangeDate,
		PseudoSSN,
		eeElectionTypeID,
		eeEventID,
		EventDate,
		PCPName1,
		PCPName2,
		EstPCP1Patient,
		EstPCP2Patient,
		AssignmentDate,
		PayPeriodCostPre,
		PayPeriodCostPost,
		GoalAmount,
		MonthlyCostPre,
		MonthlyCostPost,
		MonthlyPremium,
		Volume,
		EmployerKey,
		Rate,
		RatePer,
		TaxFlag,
		BillingCode,
		ReasonID,
		ReasonText,
		PriorCoverageMonth,
		DataChangeDate,
		AuditLogonID,
		Credits,
		OriginalVolume,
		VolumeAge,
		PaidThroughDate,
		ChangeComment
	FROM #temp2
	

END

drop table #temp1
drop table #temp2

SET NOCOUNT OFF

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
