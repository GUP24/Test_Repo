SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_FormulaValuesTmp    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_FormulaValuesTmp]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_FormulaValuesTmp]
GO
/****** Object:  Stored Procedure dbo.stp_I_FormulaValuesTmp    Script Date: 05/01/2002 3:06:56 PM ******/
CREATE Procedure stp_I_FormulaValuesTmp
	@CNFFormulaValuesTmpID int = NULL,
	@ProductsID int,
	@KeyCombinationID int,
	@eeTableKeysID int,	
	@KeyValue varchar(50),
	@EmployersID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/26/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a record in the Temp table.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @NewFormulaValuesTmpID int

Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON

	If @CNFFormulaValuesTmpID is NULL
		Select @NewFormulaValuesTmpID = isnull(max(CNFFormulaValuesTmpID), 0) + 1 from CNF_FormulaValuesTmp
	Else
		Set @NewFormulaValuesTmpID = @CNFFormulaValuesTmpID

	Insert into CNF_FormulaValuesTmp(CNFFormulaValuesTmpID,CNFProductsID,CNFKeyCombinationID,CNFeeTableKeysID,CNFKeyValue,CNFEmployersID)
		Values	(ltrim(@NewFormulaValuesTmpID),ltrim(@ProductsID),ltrim(@KeyCombinationID),ltrim(@eeTableKeysID),ltrim(@KeyValue),ltrim(@EmployersID))

	If @@Error != 0  OR @@RowCount <= 0 
		GOTO RollbackTransaction

	Goto CommitandComplete

RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewFormulaValuesTmpID
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
