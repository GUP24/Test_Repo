if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetEventDateForPerson]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetEventDateForPerson]
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		OEOpenPeriodFlag
DATE CREATED:	06/20/2002
AUTHOR: 	Pradeep Kumar
VERSION CREATED:4.5	
DESCRIPTION:	Will return the date from person table based on event selected
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
********************************************************************************/
CREATE Procedure dbo.stp_GetEventDateForPerson
(
@EventsID int, @PersonsID int, @ReturnDate smalldatetime OUTPUT
)
WITH ENCRYPTION
as

if @EventsID = 1 or @EventsID = 34 
	Begin
	Select @ReturnDate = HireDate from Persons where PersonsID = @PersonsID
	End
else if @EventsID = 22
	Begin
	Select @ReturnDate = ClassDate from Persons where PersonsID = @PersonsID
	End
else if @EventsID = 24
	Begin
	Select @ReturnDate = AddressChangeDate from Persons where PersonsID = @PersonsID
	End
else if @EventsID = 60
	Begin
	Select @ReturnDate = LocationChangeDate from Persons where PersonsID = @PersonsID
	End
return


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_GetEventDateForPerson]  TO [eeCampus]
GO


