SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_OESchedules    Script Date: 6/5/2002 2:49:21 PM 
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_OESchedules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_OESchedules]
GO




Create Procedure stp_I_OESchedules
	@eeClassID int,
	@EmployersID int,
	@BeginDate smalldatetime ,
	@EndDate smalldatetime,
	@EndCorrectDate smalldatetime = NULL,
	@Note1 varchar(1000) = NULL,
	@Note2 varchar(1000) = NULL,
	@Note3 varchar(1000) = NULL,
	@Note4 varchar(1000) = NULL,
	@Note5 varchar(1000) = NULL,
	@Note6 varchar(1000) = NULL,
	@Note7 varchar(1000) = NULL,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

	*********COMMENT INFORMATION*******
	Creation Date 		: 4/5/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts the OESchedules

	Modification Date	:
	Modified By		:
	Description		:
 Test Variable Definition

End Test Variable Definition 

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1


BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OESchedules
						(eeClassID,EmployersID,BeginDate,EndDate,EndCorrectDate,Note1,Note2,
						Note3,Note4,Note5,Note6,Note7,EmployerKey,AuditLogonID)
						Values('+ltrim(@eeClassID)+','+ltrim(@EmployersID)+',"'+ltrim(@BeginDate)+'","'+ltrim(@EndDate)+'",
						'+isnull('"'+ltrim(@EndCorrectDate)+'"',@Str1)+','+isnull('"'+ltrim(@Note1)+'"',@Str1)+','+isnull('"'+ltrim(@Note2)+'"',@Str1)+',
						'+isnull('"'+ltrim(@Note3)+'"',@Str1)+','+isnull('"'+ltrim(@Note4)+'"',@Str1)+','+isnull('"'+ltrim(@Note5)+'"',@Str1)+',
						'+isnull('"'+ltrim(@Note6)+'"',@Str1)+','+isnull('"'+ltrim(@Note7)+'"',@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
						'+ltrim(@AuditLogonID)+' )'
	

			Exec (@cmd)

			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			Goto CommitandComplete

		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

******/
