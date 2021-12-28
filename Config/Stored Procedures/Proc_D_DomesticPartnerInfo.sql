SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_DomesticPartnerInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_DomesticPartnerInfo]
GO
Create Procedure stp_D_DomesticPartnerInfo
	@EmployersID int,
	@PreviousDomesticPartnerFlag tinyint = 0,
	@NewDomesticPartnerFlag tinyint = 0,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/11/2002
	Created By			:  Yogesh P
	Description			: This Procedure deletes the information related to the Domestic Partner is related tables

	Modification Date	: 3/4/2003
	Modified By		: yogesh
	Description		: this procedure has been modified to return appropriate values to the calling code
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(100)
Declare @RelationCount int

Set @Str1 = 'Null'
Set @ReturnCode = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
		
			If (@PreviousDomesticPartnerFlag IN (1,2) and @NewDomesticPartnerFlag = 0) 
				BEGIN
					Set @cmd1 = N''+' Select @RelationCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation edr INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeDependentRelation  eedr ON 
						eedr.eeDependentRelationID = edr.eeDependentRelationID and EmployersID = '+ltrim(@EmployersID)+' and eedr.RelationType IN (3,5)'+''
					Set @paramdef = N' @RelationCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@RelationCount Output
					
					If @RelationCount > 0 
						BEGIN
							Set @cmd = 'Delete '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation from '+ltrim(@CampDBName)+'.dbo.EmployerDependentRelation edr INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeDependentRelation  eedr ON 
							eedr.eeDependentRelationID = edr.eeDependentRelationID and EmployersID = '+ltrim(@EmployersID)+' and eedr.RelationType IN (3,5)'
							Exec (@cmd)
							If @@Error <> 0 OR @@RowCount <= 0
								GOTO RollbackTransaction
							If @cmd = "" OR @cmd is NULL
								GOTO RollbackTransaction
							
								GOTO 	CommitandComplete
						END
					Else
						BEGIN
							Set @ReturnCode = -1
							GOTO ReturnResult
						END
				END
		END
				GOTO ReturnResult
				
RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
Grant Execute on stp_D_DomesticPartnerInfo to configuser
GO
 
