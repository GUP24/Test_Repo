SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_V_DependencyProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_V_DependencyProducts]
GO

Create Procedure stp_V_DependencyProducts
	@ProductsID int,
	@EmployersID int,
	@OptionsID int  = NULL,
	@DependencyProductFlag tinyint,
	@NYFlag tinyint,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 
	Created By			: Yogesh P
	Description				: This procedure implements the changes that affect the Dependency Product functionality.

	Modification Date	: 12/16/2002
	Modified By			: Yogesh P
	Description				: This procedure handles the new scenario where the Configuration of Dependency Products is on a seperate page.
	
	Modification Date	: 1/10/2003
	Modified By			: Yogesh P
	Description				:  The logic to handle DependencyProductFlag = 1 and PreDependencyProductFlag in (2,3) has been corrected
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)

Declare @OptionTableName varchar(50)
Declare @DepProductTableName varchar(50)
Declare @OptionCount int

Declare @PreDependencyFlag tinyint

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	If (@OptionsID is NULL OR @OptionsID  = 0) and @DependencyProductFlag in (1)
		BEGIN
			Set @ReturnCode = 4
			GOTO ReturnResult
		END
			
	If @NYFlag = 0
			BEGIN
				Set @OptionTableName = 'Options'
				Set @DepProductTableName = 'DependencyProducts'
			END
		Else If @NYFlag = 1
			BEGIN
				Set @OptionTableName = 'NextYearOptions'
				Set @DepProductTableName = 'NextYearDependencyProducts'
			END

	If @OptionsID is NOT NULL OR @OptionsID > 0
		BEGIN
		 	Set @cmd1 = N''+' Select @PreDependencyFlag = DependencyProductFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
	 		Where OptionsID = '+ltrim(@OptionsID)
	 		Set @paramdef = N' @PreDependencyFlag tinyint Output '
	 		Exec sp_executesql @cmd1,@paramdef,@PreDependencyFlag Output
	 	END
	Else
		BEGIN
			Set @cmd1 = N''+'Select @PreDependencyFlag = DependencyProductFlag from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
			Where ProductsID = '+ltrim(@ProductsID)+' and OptOutFlag = 0 and DependencyProductFlag != 1 '
	 		Set @paramdef = N' @PreDependencyFlag tinyint Output '
	 		Exec sp_executesql @cmd1,@paramdef,@PreDependencyFlag Output
	 		
	 		If @PreDependencyFlag is NULL
	 			Set @PreDependencyFlag = 0
		END

	If @PreDependencyFlag  = 0
		BEGIN
			Set @cmd1 = N''+' Select @OptionCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' Where ProductsID= '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+'
			and OptOutFlag =  0 and DependencyProductFlag = 1'
			Set @paramdef = N' @OptionCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@OptionCount Output
				
			If @DependencyProductFlag in (2,3)
				BEGIN
					If @OptionCount  > 0
						BEGIN
							Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DepProductTableName)+' Where
							PrimaryProductID = '+ltrim(@ProductsID)+'  and EmployersID = '+ltrim(@EmployersID)
							--and PrimaryOptionsID != '+ltrim(@OptionsID)+'
							Exec (@cmd)
						END
						/** Updates all the Options for that Product for the Dependency.**/
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = '+ltrim(@DependencyProductFlag)+' Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 0 '
										--OptionsID != '+ltrim(@OptionsID)+' 	and 
						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

						GOTO CommitandComplete
				END

			Set @cmd1 = N''+' Select @OptionCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' Where ProductsID= '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+'
			and OptOutFlag =  0 and DependencyProductFlag IN (2,3)'
			Set @paramdef = N' @OptionCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@OptionCount Output

			If @DependencyProductFlag = 1
				BEGIN
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
					Set DependencyProductFlag = 1 Where ProductsID = '+ltrim(@ProductsID)+'
					and OptionsID = '+ltrim(@OptionsID)+' 	and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 0 '

					Exec (@cmd)
					If @@Error != 0 
						GOTO RollbackTransaction

					GOTO CommitandComplete
				END					
		END
		Else If @PreDependencyFlag > 0
			BEGIN
				If (@DependencyProductFlag in (2,3) and @PreDependencyFlag in (0,1))
					BEGIN
					-- Delete rows from the Dependency table for the Product and check whether there is any other Option having the Dependency
						Set @cmd1 = N''+' Select @OptionCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' Where
						ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' and DependencyProductFlag  = 1 '
						Set @paramdef = N' @OptionCount int Output '
						Exec sp_executesql @cmd1,@paramdef,@OptionCount Output
			
						If @OptionCount > 0
							BEGIN
								Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DepProductTableName)+' Where
									PrimaryProductID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
								Exec (@cmd)
							END
			
					-- Update all Options for the Product With the same Dependency ProductFlag
					-- Exception of OptOut Option
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = '+ltrim(@DependencyProductFlag)+' Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 0 '
						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

						GOTO CommitandComplete
					END
				Else If (@DependencyProductFlag in (0,1) and @PreDependencyFlag in (2,3))
					BEGIN
						Set @cmd = ' Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DepProductTableName)+' Where PrimaryProductID = '+ltrim(@ProductsID)+' and
						EmployersID = '+ltrim(@EmployersID)
						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 0 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)
						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction
						
						If @DependencyProductFlag = 1
							BEGIN
								Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
								Set DependencyProductFlag = 1 Where ProductsID = '+ltrim(@ProductsID)+'
								and EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)
								Exec (@cmd)
								If @@Error != 0 
									GOTO RollbackTransaction
							END
						
						GOTO CommitandComplete
					END
				Else If (@DependencyProductFlag = 2 and @PreDependencyFlag = 3)
					BEGIN
					-- Delete row from the DependencyProductFlag and Update all Options to 2
					-- Exception of OptOut Option
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 2 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 0 '

						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction
						-- Updates the OptOut Option to Dependency = 0	
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 0 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 1 '
						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

						GOTO CommitandComplete
					END
				Else If (@DependencyProductFlag = 3 and @PreDependencyFlag = 2)
					BEGIN
						-- Delete row from the DependencyProductFlag and Update all Options to 3
						-- Exception of OptOut Option
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 3 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 0 '

						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction
						-- Updates the OptOut Option to 0
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 0 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptOutFlag = 1 '

						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

							GOTO CommitandComplete
					END
				Else If (@DependencyProductFlag = 0 and @PreDependencyFlag = 1)
					BEGIN
						Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+'
						Set DependencyProductFlag = 0 Where ProductsID = '+ltrim(@ProductsID)+'
						and EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)

						Exec (@cmd)
						If @@Error != 0 
							GOTO RollbackTransaction

							GOTO CommitandComplete
					END
				Else 
					BEGIN
						Set @ReturnCode = 0
						GOTO CommitandComplete
					END
			END

			Set @ReturnCode = -1
			GOTO ReturnResult
			
RollbackTransaction:
	Set @ReturnCode = 1
	GOTO ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_V_DependencyProducts to configuser
GO
 


