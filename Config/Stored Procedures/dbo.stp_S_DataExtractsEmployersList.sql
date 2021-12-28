SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractsEmployersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractsEmployersList]
GO

Create Procedure stp_S_DataExtractsEmployersList
	@EmployersID int,	
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/8/2004
	Created By		: Carlis Knight
	Description		: This Procedure returns the List of DataExtracts

	Modification Date	: 3/14/2005
	Modified By		: yogesh
	Description		: changed the field length of @cmd as it was failing when trying to access the remote server. TD 3483

	Modification Date	:
	Modified By		:
	Description		:
**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select DataExtractsID,DataExtractName,description
			From '+ltrim(@CampDBName)+'.dbo.DataExtractDescription 
			Where employersID = '+ltrim(@employersID)+'
			Order By DataExtractName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON
GO
 

