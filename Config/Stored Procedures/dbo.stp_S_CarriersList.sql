SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CarriersList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CarriersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CarriersList]
GO


/****** Object:  Stored Procedure dbo.stp_S_CarriersList    Script Date: 05/01/2002 3:08:16 PM ******/

Create Procedure stp_S_CarriersList
	@CNFServerInfoID int
as

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName Output

	Set @cmd = 'Select CarriersID,Name,ContactFirstName,ContactLastName,Phone,ContactPhone from '+ltrim(@CampDBName)+'.dbo.Carriers 
	Order By Name'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_CarriersList to configuser
GO
 

