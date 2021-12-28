SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DataExtractsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DataExtractsList]
GO

Create Procedure dbo.stp_S_DataExtractsList
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 5/21/2004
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
Declare @cmd varchar(750)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select de.DataExtractsID,de.storedProcedure,de.defaultDataExtractName,de.defaultDescription
			From '+ltrim(@CampDBName)+'.dbo.DataExtracts de Order By de.defaultDataExtractName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

