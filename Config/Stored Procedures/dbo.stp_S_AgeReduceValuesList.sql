SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeReduceValuesList    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AgeReduceValuesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AgeReduceValuesList]
GO
/****** Object:  Stored Procedure dbo.stp_S_AgeReduceValuesList    Script Date: 05/01/2002 3:08:16 PM ******/
Create Procedure stp_S_AgeReduceValuesList
	@AgeReduceRulesID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/19/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of AgeReduceValues for the AgeReduction

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @AgeReduceRulesID int
Declare @CNFServerInfoID int

Set @AgeReduceRulesID = 1
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select arv.AgeRecordID,arv.AgeReduceRulesID,arv.EmployersID,arv.Age,
			arv.PercentReduce,arv.eeCoverageLevelsID,eec.CoverageLevelDescription,arv.EmployerKey,
			arv.DataChangeDate,arv.AuditLogonID,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = arv.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.AgeReduceValues arv  INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeCoverageLevels eec
			ON arv.eeCoverageLevelsID = eec.eeCoverageLevelsID Where arv.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+'  Order By arv.AgeRecordID '
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT Execute On stp_S_AgeReduceValuesList to configuser
GO

