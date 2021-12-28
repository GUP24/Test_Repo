
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetEventIDAndDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetEventIDAndDate]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetEventIDAndDate
	@intPersonsID int, 
	@intProductsID int,
	@intEvtID int OUTPUT, 
	@dtEvtDate smalldatetime OUTPUT 
AS

/********************************************************************************
FOR:		[Calculating Event ID and Event Date for a Person and Product]
CAMPUS VERSION: [4.5]
DATE CREATED:	[8/26/2002]
AUTHOR: 	[Subhash]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_________________________________________________________________________________________________________________
6/7/2005	Subhash		Changes for 6.6 
6/5/2006	Carlis Knight	TD #4979 - Release 7.33728 - Allowing for no class change event to be configured.
*****************************************************************************************************************/

SET NOCOUNT ON

-- Begin test data
--DECLARE @intPersonsID int, @intProductsID int, @intEvtID int , @dtEvtDate smalldatetime
--SELECT	@intPersonsID = 127905, @intProductsID = 108
-- End test data

Declare @HireDate smalldatetime, @ClassDate smalldatetime, @eeClsID int, @PrevClsID int, @intEmployersID int
Declare @eeEventsID int, @eeEventDate smalldatetime

Select 	@HireDate = HireDate, @ClassDate = ClassDate, @eeClsID = eeClassID, @PrevClsID = PreviouseeClassID, @intEmployersID = EmployersID
From 	Persons 
Where PersonsID = @intPersonsID

Select 	Top 1 @eeEventsID = eeEventsID, @eeEventDate = EventDate
From 	EventTracker 
Where 	PersonsID = @intPersonsID
	And (StatusFlag = 0 And ((DateDiff(day, EventCloseDate,getdate()) = 0 AND DateDiff(day, DateClosed, getdate()) = 0) 
					OR (DateDiff(day,EventCloseDate,DateClosed)< 0 AND DateDiff(day, DateClosed, getdate()) = 1))
		)
	And eeEventsID in (22,60,24,84,67)
Order by DatachangeDate Desc

If @eeEventsID IS NULL
	Begin
		If (@HireDate = @ClassDate)
			begin
				select @intEvtID = 1, @dtEvtDate = @HireDate
			end
		Else
			begin
				if (Select 	count(*) 
					from 	ClassesOptions 
						Inner Join DefaultProductCoverage ON ClassesOptions.ProductsID = DefaultProductCoverage.ProductsID 
						AND ClassesOptions.OptionsID = DefaultProductCoverage.DefaultOptionsID 
					where 	ClassesOptions.eeClassID = @PrevClsID 
						and ClassesOptions.ProductsID = @intProductsID ) > 0 
					Begin
						select @intEvtID = 1, @dtEvtDate = @HireDate
					End
				else if(Select 	count(*) 
					from 	ClassesOptions 
						Inner Join DefaultProductCoverage ON ClassesOptions.ProductsID = DefaultProductCoverage.ProductsID 
						AND ClassesOptions.OptionsID = DefaultProductCoverage.DefaultOptionsID 
					where 	ClassesOptions.eeClassID = @eeClsID 	
						and ClassesOptions.ProductsID = @intProductsID ) > 0 
					Begin
						if exists(SELECT * FROM EmployersEvents WHERE eeEventsID = 22 AND EmployersID = @intEmployersID)
							select @intEvtID = 22,  @dtEvtDate = @ClassDate
						else
							select @intEvtID = 1,  @dtEvtDate = @HireDate
					End
				else
					select @intEvtID = 0, @dtEvtDate = NULL
			end
	End
Else
	Begin
		SET @intEvtID = @eeEventsID
		SET @dtEvtDate = @eeEventDate
	End
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
