
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_OEOpenPeriodFlag]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_OEOpenPeriodFlag]
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		OEOpenPeriodFlag
CAMPUS VERSION: 4.5
DATE CREATED:	07/25/2000
AUTHOR: 	Pradeep Kumar
DESCRIPTION:	Will return whether Open enrollment is on for a employee or not
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
06/20/02	PK		Accomodating the changes of OESchedule Table
********************************************************************************/
CREATE Procedure dbo.stp_OEOpenPeriodFlag
(
@PersonsID int, @ReturnFlag int OUTPUT
)
WITH ENCRYPTION
as
declare @cnt int
select 	@ReturnFlag = 0
Select 	@cnt = Count(*) from OESchedules O , Persons P where (O.eeClassID = 0 or O.eeclassID = P.eeClassID) and
	(O.EmployersID = P.EmployersID) and (O.EmployersLocationID = 0 or O.EmployersLocationID = P.EmployersLocationID)
	and P.PersonsID  =  @PersonsID and datediff(day, BeginDate, getdate()) > = 0   and datediff (day, getDate(),EndDate) >= 0  

if @cnt > 0 
 	begin
  		select @ReturnFlag = 1
 	end
else 
 	begin
		Select @cnt = Count(*) from EventTracker ET, Persons P where P.PersonsID = ET.PersonsID
			and P.PersonsID  =  @PersonsID and datediff(day, EventDate, getdate()) > = 0   
			and datediff (day, getDate(), EventCloseDate) >= 0  and eeEventsID = 2
  		If @cnt > 0 
			select @ReturnFlag = 1
		Else
			select @ReturnFlag = 0

 	end
 
--Select @ReturnFlag 

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_OEOpenPeriodFlag]  TO [eeCampus]
GO


