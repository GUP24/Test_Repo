SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_TransferDataDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_TransferDataDetails]
GO

Create Procedure stp_S_TransferDataDetails
	@JobID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @CNFServerInfoID int
BEGIN

	Select @CNFServerInfoID = ServerID from CNF_DataTransfer where DataTransferJobID = @JobID
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select dt.LogonEmail,dt.EmployersID,e.Name,dt.RequestDate,dt.CompletionDate from CNF_DataTransfer dt INNER JOIN
			'+LTRIM(@CampDBName)+'.dbo.Employers e ON dt.EmployersID = e.EmployersID and dt.DataTransferJobID = '+ltrim(@JobID)

	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

