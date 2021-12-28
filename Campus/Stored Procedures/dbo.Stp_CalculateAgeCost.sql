
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

--OK for Campus 4.0 - PK
CREATE Procedure stage.Stp_CalculateAgeCost
(
@CostAgeReduceRuleID int , @Age int, @eeCoverageLevelsID int, @EmployersID int ,@ProcCall int, @AgeCost decimal(18,8) output
)

as
--=============== Verified for Campus 4.5 -- Logic OK -- PK ===============================


/********************************************************************************
FOR:		[CalculateAgeCost]
CAMPUS VERSION: [4.5]
DATE CREATED:	[06/01/2000]
AUTHOR: 	[Pradeep Kumar]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
[06/05/02]	[Subhash]	[Procedure Encrypted]
01/14/2003	Tamara		Changed Float to decimal 
03/26/2004	yogesh		This procedure can also return a flat amount based result
06/03/2009	Leland		Commented out logic around @ProcCall as it was not doing anything
						Also altered logic to pull the values in one query instead of using a cursor.
********************************************************************************/

declare @AgeValue int, @AgeCostFromTbl int
declare @PercentReduce decimal(18,8)
declare @UseCovLevelFlag int


Set nocount on

Set @AgeCost = 0

Select @UseCovLevelFlag = UseCovLevelFlag from AgeReduceRules where AgeReduceRulesID = @CostAgeReduceRuleID

if @eeCoverageLevelsID is null set @eeCoverageLevelsID = 0

--if @ProcCall = 1
	--begin
		--set @PercentReduce = 1
	--end
--else if @ProcCall = 2
	--begin
		--set @PercentReduce = 0
	--end

if @UseCovLevelFlag = 0  
	select top 1 @AgeCost = PercentReduce from AgeReduceValues where AgeReduceRulesID = @CostAgeReduceRuleID and
		 employersid = @EmployersID and Age <= @Age order by age desc
else
	select top 1 @AgeCost = PercentReduce from AgeReduceValues where AgeReduceRulesID = @CostAgeReduceRuleID and
		 eeCoverageLevelsID = @eeCoverageLevelsID and employersid = @EmployersID and Age <= @Age order by age desc

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
