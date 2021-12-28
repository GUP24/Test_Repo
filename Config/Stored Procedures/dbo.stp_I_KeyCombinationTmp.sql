SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_KeyCombinationTmp    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_KeyCombinationTmp]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_KeyCombinationTmp]
GO
/****** Object:  Stored Procedure dbo.stp_I_KeyCombinationTmp    Script Date: 05/01/2002 3:06:56 PM ******/
Create Procedure stp_I_KeyCombinationTmp
	@CombinationTmpID int = NULL,
	@KeyCount int ,
	@eeTableKeysID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/25/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts the data into a temporary table and returns the NewID

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @NewCombinationTmpID int

Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @CombinationTmpID is NULL
				Select @NewCombinationTmpID = isnull(max(CNFCombinationTmpID),0) + 1 from CNF_KeyCombinationTmp
			Else
				Set @NewCombinationTmpID =@CombinationTmpID

			If (@NewCombinationTmpID is NOT NULL) OR (@NewCombinationTmpID != 0 )
				BEGIN
					Insert into CNF_KeyCombinationTmp(CNFCombinationTmpID,CNFeeTableKeysID,CNFKeyCount)
						Values(@NewCombinationTmpID,@eeTableKeysID,@KeyCount)
					GOTO CommitandComplete
				END
			Else
				GOTO RollbackTransaction
		END
	Else
		GOTO RollbackTransaction

	RollBackTransaction:
		Set @ReturnCode = 1
		Set @NewID = 0
		Goto ReturnResult
	CommitandComplete:
		Set @ReturnCode = 0
		Set @NewID = @NewCombinationTmpID
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
