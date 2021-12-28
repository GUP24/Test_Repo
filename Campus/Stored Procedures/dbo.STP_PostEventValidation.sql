/* Template for Creating Stored Procedure */

if exists (select * from sysobjects where id = object_id(N'[dbo].[STP_PostEventValidation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[STP_PostEventValidation]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Post Event validation
CAMPUS VERSION: [4.5]
DATE CREATED:	06/25/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/
CREATE PROCEDURE dbo.STP_PostEventValidation
(
@intPersonsID int, @intEventsID int, @intExtDays int, @EventDate smalldatetime, @ReturnFlag int output
)
WITH ENCRYPTION
AS

Declare @eeClassID int, @EmpLocID int, @EmpID int, @OEID int, @Cnt1 int
Declare @DateEnd smalldatetime

If @intEventsID = 2 
	Begin
	Set @DateEnd = dateadd(day, @intExtDays, @EventDate)
	--Select @DateEnd
	Select @eeClassID = eeClassID , @EmpLocID = EmployersLocationID, @EmpID = EmployersID from Persons
	Where PersonsID = @intPersonsID

	if(Select count(*) from OESchedules where eeClassID = @eeClassID  and EmployersLocationID = @EmpLocID 
			and EmployersID = @EmpID and Begindate <= @DateEnd and enddate >= @DateEnd) > 0
		Begin
		Set @ReturnFlag	= 0 -- False
		--Select '1'
		return
		end
	Select top 1 @OEID = OESchedulesID from OESchedules where eeClassID = @eeClassID and
	EmployersLocationID = @EmpLocID and EmployersID = @EmpID and Enddate  < @Eventdate 
	order by EndDate Desc

	if (@OEID is null) or (@OEID = 0)
		Begin
		Set @ReturnFlag	= 0 -- False
		--Select '2'
		return
		end
	Else
		Begin
		SELECT @Cnt1 = COUNT(*) FROM dbo.OEScheduleProducts INNER JOIN dbo.NextYearProducts ON 
    		dbo.OEScheduleProducts.ProductsID = dbo.NextYearProducts.ProductsID
		WHERE (dbo.NextYearProducts.ProductPlanStartDate > @DateEnd)
		if @cnt1 > 0
			Begin
			Set @ReturnFlag	= 1 -- True
			return
			end
		else	
			Begin
			Set @ReturnFlag	= 0 -- False
			--Select '3'
			return
			end
		End
	End
else
	Set @ReturnFlag	= 1 -- True
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[STP_PostEventValidation]  TO [eeCampus]
GO
