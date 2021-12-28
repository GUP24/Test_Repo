
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.Stp_IsNewHire
@PersonsID INT,
@IsNewHire INT OUTPUT

AS

/********************************************************************************
FOR:		[Returns Person NewHire Status]
CAMPUS VERSION: [5.5]
DATE CREATED:	[4/1/2004]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
6/3/2004	yogesh			added logic as per the VB code to ensure consistency
1/15/2010	Subhash			Grace period rule logic included QC# 10187
********************************************************************************/
/**

declare @PersonsID INT,
@IsNewHire INT 
set @PersonsID = 60794


**/
declare @HireDate smalldatetime, @LastTermDate smalldatetime,
	@ReInstatementMaxDays int, @GracePeriod int, @UseGracePeriodRule tinyint, @GracePeriodWaitingRuleID int,
	@datTempEffDate smalldatetime

SET NOCOUNT ON

Set @IsNewHire = 0

Select @HireDate = HireDate,@LastTermDate = LastTerminationDate,@ReInstatementMaxDays = ReInstatementMaxDays, 
@GracePeriod = GracePeriod,  @UseGracePeriodRule = UseGracePeriodRule, @GracePeriodWaitingRuleID = GracePeriodWaitingRuleID
from Persons p 
INNER JOIN Employers e ON p.EmployersID = e.EmployersID
INNER JOIN EmployersEvents ev ON ev.EmployersID = e.EmployersID and ev.eeEventsID = 1
Where p.PersonsID = @PersonsID

if @UseGracePeriodRule = 1
	EXEC stp_CalculateBeginandChangeDate @GracePeriodWaitingRuleID, @HireDate, @datTempEffDate OUTPUT
else
	set @datTempEffDate = @HireDate

if (@LastTermDate is Null and datediff(day,dateadd(day,@GracePeriod,@datTempEffDate), getdate()) <= 0) OR 
	(@LastTermDate is NOT NULL and datediff(day,@LastTermDate,@HireDate) > @ReInstatementMaxDays and
			datediff(day,dateadd(day,@GracePeriod,@datTempEffDate), getdate()) <= 0)
	set @IsNewHire = 1



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

