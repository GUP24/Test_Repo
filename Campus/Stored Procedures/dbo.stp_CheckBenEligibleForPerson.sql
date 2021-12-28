
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_CheckBenEligibleForPerson]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_CheckBenEligibleForPerson]
GO
/******************************************************************************************
AUTHOR:		Pradeep Kumar
DATE CREATED:	07/07/2002
DESCRIPTION:	This procedure will return information about Product and Person to manage 
		Benefciary or Not. This is used for Beneficiary management Feature of Campus.
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_CheckBenEligibleForPerson]
(
	@intPersonsID	INT,
	@intEmployersID	INT,
	@intProductsID  INT
)
WITH ENCRYPTION
AS

Declare @EligibleFlag int
Declare @OptionsID int
Set @EligibleFlag = 0 -- Not eligible
Select @OptionsID = OptionsID from PersonCoverage Where PersonsID = @intPersonsID AND EmployersID = @intEmployersID
	AND ProductsID = @intProductsID AND ((PersonCoverage.CoverageEndDate IS NULL) OR ((DateDiff(day,getDate(),
	PersonCoverage.CoverageEndDate) > 0) AND DateDiff(day,PersonCoverage.CoverageChangeDate,PersonCoverage.CoverageEndDate) <> 0))
--Select 'PC', @OptionsID
if (@OptionsID is not null) and (@OptionsID > 0)
	Begin
	if (Select OptOutFlag from Options Where OptionsID = @OptionsID) = 0
		Begin
		Set @EligibleFlag = 1
		End
	End
if  @EligibleFlag  = 0 
	Begin
	SELECT  @OptionsID = OptionsID From AppPersonCoverage WHERE PersonsID = @intPersonsID AND EmployersID = @intEmployersID
		AND ProductsID = @intProductsID AND ((AppPersonCoverage.CoverageEndDate IS  NULL) OR 
		((DateDiff(day,getDate(),AppPersonCoverage.CoverageEndDate) > 0) 
		AND DateDiff(day,AppPersonCoverage.CoverageChangeDate,AppPersonCoverage.CoverageEndDate) <> 0))
--	Select 'APP', @OptionsID
	if (@OptionsID is not Null) and (@OptionsID > 0 )
		Begin
		if (Select OptOutFlag from Options Where OptionsID = @OptionsID) = 0
			Begin
			Set @EligibleFlag = 1
			End
		End
	End
if  @EligibleFlag  = 0 
	Begin
	SELECT  @OptionsID = OptionsID From PendingPersCoverage WHERE PersonsID = @intPersonsID AND EmployersID = @intEmployersID
		AND ProductsID = @intProductsID AND ((PendingPersCoverage.CoverageEndDate IS  NULL) OR 
		((DateDiff(day,getDate(),PendingPersCoverage.CoverageEndDate) > 0) 
		AND DateDiff(day,PendingPersCoverage.CoverageChangeDate,PendingPersCoverage.CoverageEndDate) <> 0))
--	Select 'APP', @OptionsID
	if (@OptionsID is not Null) and (@OptionsID > 0 )
		Begin
		if (Select OptOutFlag from Options Where OptionsID = @OptionsID) = 0
			Begin
			Set @EligibleFlag = 1
			End
		End
	End
Select @EligibleFlag As EligibleFlag

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_CheckBenEligibleForPerson]  TO [eeCampus]
GO