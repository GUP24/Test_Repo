SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeIRSEventList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeIRSEventList]
GO
/****** Object:  Stored Procedure dbo.stp_S_eeIRSEventList    Script Date: 04/26/2005 4:26:17 PM ******/
Create Procedure dbo.stp_S_eeIRSEventList
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/26/05
	Created By		: Steven
	Description		: This Procedure returns a list of eeIRSEvents

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int

Set @CNFServerInfoID = 4
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select eeIRSEventID, IRSEventName, IRSEventDescription, IsDefaultFlag from '+ltrim(@CampDBName)+'.dbo.eeIRSEvent order by IsDefaultFlag desc, IRSEventName'
--	print @cmd
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
