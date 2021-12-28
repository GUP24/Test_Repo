CREATE PROCEDURE stage.sp_br_DataIO_DynamicMapping
								(
								@intClientID		int, 
								@intJobID			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intProcessGroupID	int,
								@intPrintSQLOnly	int = 0
								)


AS


/******************************************************************
Purpose : This Proc will perform Dynamic Mapping for BATL Jobs

Inputs  : ClientID
          JobID
	  JobRunLogID
	  ProcessGroupID
		
Returns : None

Authors	: Bobby Viall			10/07/2010

History	: Richard W Collins  		03-June-2014
	  QC #188782 - Added logic to support for new @dteJobRunDate 
	  to be replaced by RegistryKey JobRunDate

          QC #201803                    11-May-2015
          Added @varPolicyNumber to Dynamic Mapping
          
          Richard W Collins             19-Oct-2015
          QC #204525                    
          Added @varPlanYear to Dynamic Mapping
          Added @varGeneric to Dynamic Mapping

		  Richard W Collins             15-Jun-2016     QC #205948
		  Added call to  sp_br_DataIO_DynamicMappingRegistry
		  to return configured @token string replacements from
		  mapDMRegistry per job.

		  Scott Powell					11-Nov-2016  QC's 206665, 206666, 206667
		  increase size of SQL fields from varchar(1000) and varchar(8000) to varchar(MAX)
Notes	:
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@varLogMsg		varchar(500)

DECLARE	@intDMTableID	int

DECLARE @varInsertFieldName			varchar(255)
DECLARE @intColumnOrder				int
DECLARE @intDMTypeID				int
DECLARE @varSelectTableAlias		varchar(255)
DECLARE @varSelectFieldName			varchar(255)
DECLARE @varSelectConstant			varchar(255)
DECLARE @varSelectSpecialFieldData	varchar(MAX)

DECLARE	@varSQL						varchar(MAX)
DECLARE	@varInsert					varchar(MAX)
DECLARE	@varSelect					varchar(MAX)
DECLARE	@varFrom					varchar(MAX)
DECLARE	@varWhere					varchar(MAX)
DECLARE	@intInsertFieldFlag			int

DECLARE @varTableName				varchar(255)
DECLARE	@intFromClause				int
DECLARE	@intWhereClause				int
DECLARE	@intDMTableClauseJobID		int

DECLARE	@numIsaRecordID				numeric
DECLARE	@numGsRecordID				numeric
DECLARE	@numStRecordID				numeric

DECLARE @varWhereClause1			varchar(255)
DECLARE	@varWhereClause2			varchar(255)
DECLARE	@varFromClause1				varchar(255)
DECLARE	@varFromClause2				varchar(255)
DECLARE @vcRegValue                          as varchar(255) 
DECLARE	@intSTCount					int

/*********************************************************
	Retrieve Employer Override Variable
**********************************************************/
SET @varLogMsg = 'Registry Key: EmployerOverride'

DECLARE @varEmployerOverride		varchar(255)
SET		@varEmployerOverride = ''

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'EmployerOverride', 
							@varEmployerOverride OUTPUT

SET @varEmployerOverride = ISNULL(@varEmployerOverride,'')

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*********************************************************
	Get the Where clause stuff
**********************************************************/
SET @varLogMsg = 'Registry Key: @varWhereClause1'

EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'@varWhereClause1', 
							@varWhereClause1 OUTPUT

IF @varWhereClause1 IS NULL
	SET @varWhereClause1 = ''

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Registry Key: @varWhereClause2'

EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'@varWhereClause2', 
							@varWhereClause2 OUTPUT
IF @varWhereClause2 IS NULL
	SET @varWhereClause2 = ''

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Registry Key: @varFromClause1'

EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'@varFromClause1', 
							@varFromClause1 OUTPUT
IF @varFromClause1 IS NULL
	SET @varFromClause1 = ''

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Registry Key: @varFromClause2'

EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'@varFromClause2', 
							@varFromClause2 OUTPUT
IF @varFromClause2 IS NULL
	SET @varFromClause2 = ''

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************
	Get the Cursor for all the mappings that need to be done
**********************************************************************/
SET @varLogMsg = 'Cursor: List of mappings'

DECLARE csrDM CURSOR FAST_FORWARD FOR
	SELECT	mapDMTableID
	FROM    mapJobsDMTable    
	WHERE   mapJobsID		= @intJobID
		AND	ProcessGroupID	= @intProcessGroupID
	ORDER BY ProcessOrder

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


SET NOCOUNT ON
OPEN csrDM
FETCH NEXT FROM csrDM INTO @intDMTableID
WHILE (@@fetch_status <> -1)
	BEGIN
		IF (@@FETCH_STATUS <> -2)
		BEGIN
    		/*** Get the TableName to see if it is an 834 table ***/
			SET @varLogMsg = 'Get the TableName to see if it is an 834 table'

			SELECT	@varTableName		= T.TableName
			FROM	mapTables T
			INNER JOIN mapDMTable DMT 
				ON	T.mapTablesID		= DMT.mapTablesID
			WHERE	DMT.mapDMTableID	= @intDMTableID

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
					
			/*** See if the Table is an 834 Table ***/
			IF	PATINDEX('DataIO834%', @varTableName) > 0
				BEGIN
					/* Get the ISA Record */
					SET @varLogMsg = 'Get the ISA Record'

					SELECT	TOP 1 @numIsaRecordID	= RecordID
					FROM	DataIO834ISA
					WHERE	mapJobID				= @intJobID
					ORDER BY RecordID DESC

					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
					
					/* Get the GS Record */
					SET @varLogMsg = 'Get the GS Record'

					SELECT	TOP 1 @numGsRecordID	= RecordID
					FROM	DataIO834GS
					WHERE	mapJobID				= @intJobID
					ORDER BY RecordID DESC

					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END

					/* Get the ST Record */
					SET @varLogMsg = 'Get the ST Record'

					SELECT	TOP 1 @numStRecordID	= RecordID
					FROM	DataIO834ST
					WHERE	mapJobID				= @intJobID
					ORDER BY RecordID DESC

					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
				END
					
    		/***************************************************
    			Build the Insert for one of the DM Tables
    		***************************************************/
    		SET @varLogMsg = 'Cursor: Build the Insert for one of the DM Tables'

			DECLARE CsrFields CURSOR FAST_FORWARD FOR
				SELECT	InsertFieldName,
						ColumnOrder,
						mapDMMapTypeID,
						SelectTableAlias,
						SelectFieldName,
						SelectConstant,
						SelectSpecialFieldData
				FROM    mapDMField    
				WHERE   mapJobsID		= -2
					AND	mapDMTableID	= @intDMTableID
					AND	InsertFieldName	NOT IN 
						(
						SELECT	InsertFieldName
						FROM	mapDMField
						WHERE	mapJobsID		= @intJobID
							AND	mapDMTableID	= @intDMTableID
						)
				UNION
				SELECT	InsertFieldName,
						ColumnOrder,
						mapDMMapTypeID,
						SelectTableAlias,
						SelectFieldName,
						SelectConstant,
						SelectSpecialFieldData
				FROM    mapDMField    
				WHERE   mapJobsID		= @intJobID
					AND	mapDMTableID	= @intDMTableID
				ORDER BY ColumnOrder
			
			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
			/***************************
				Clear the working vars
			***************************/
			SET	@varInsert = ''
			SET	@varSelect = ''
			SET	@varFrom = ''
			SET	@varWhere = ''
			SET	@varSql = ''
		
			SET NOCOUNT ON
			OPEN CsrFields
			FETCH NEXT FROM CsrFields INTO @varInsertFieldName, @intColumnOrder, @intDMTypeID, 
											@varSelectTableAlias, @varSelectFieldName, 
											@varSelectConstant, @varSelectSpecialFieldData
			
			SET @varLogMsg = 'Building the Insert statement for one of the DM Tables'

			WHILE (@@fetch_status <> -1)
				BEGIN		
					IF (@@FETCH_STATUS <> -2)		
						BEGIN
							SET	@intInsertFieldFlag = 1
		    				--SET	@varInsert = @varInsert + '[' + @varInsertFieldName + '], '
					    	
		    				IF @intDMTypeID = 1
		    					SET	@varSelect = @varSelect + '[' + @varSelectTableAlias + '].[' + @varSelectFieldName + '], '
					    		
		    				IF @intDMTypeID = 2
		    					IF (@varInsertFieldName = 'IsaRecordID')
		    						BEGIN
		    							IF (@varTableName != 'DataIO834ISA')
		    								SET @varSelect = @varSelect + CAST(@numIsaRecordID as varchar) + ', ' 
		    						END
		    					ELSE IF (@varInsertFieldName = 'GsRecordID')
		    						BEGIN
		    							IF (@varTableName != 'DataIO834GS')
		    								SET @varSelect = @varSelect + CAST(@numGsRecordID as varchar) + ', ' 
		    						END
		    					ELSE IF (@varInsertFieldName = 'StRecordID')
		    						BEGIN
		    							IF (@varTableName != 'DataIO834ST')
		    								SET @varSelect = @varSelect + CAST(@numStRecordID as varchar) + ', ' 
		    						END
		    					ELSE
		    						BEGIN
		    							--SET @varSelect = @varSelect + 'NULL, ' 
		    							SET	@intInsertFieldFlag = 0
		    						END
					    			
		    				IF @intDMTypeID = 3
		    					SET @varSelect = @varSelect + @varSelectConstant + ', '
					    		
		    				IF @intDMTypeID = 4
		    					BEGIN
			    					SET @varSelect = @varSelect + @varSelectSpecialFieldData + ', '
		    					END
					    	
		    				IF	@intInsertFieldFlag = 1
		    					BEGIN
			    					SET	@varInsert = @varInsert + '[' + @varInsertFieldName + '], '		    	
									SET	@varInsert = @varInsert + CHAR(13) + CHAR(10) + CHAR(9)
									SET	@varSelect = @varSelect + CHAR(13) + CHAR(10) + CHAR(9)
								END	
				
						END

					FETCH NEXT FROM CsrFields INTO @varInsertFieldName, @intColumnOrder, @intDMTypeID, 
													@varSelectTableAlias, @varSelectFieldName, 
													@varSelectConstant, @varSelectSpecialFieldData
				END
				
			CLOSE CsrFields
			DEALLOCATE CsrFields

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 1
					GOTO ERRORHANDLER
				END
						
						    
    		/************************************************
    			Fix the Insert / Select Statement
    		************************************************/
    		SET @varLogMsg = 'Fix the Insert / Select statement'

			IF (LEN(@varSelect) > 0)
    			BEGIN    			
    				/**** Get the Table ***/
    				/*
    				SELECT	@varTableName = T.TableName
    				FROM	mapTables T
							INNER JOIN mapDMTable DMT ON T.mapTablesID = DMT.mapTablesID
					WHERE	DMT.mapDMTableID = @intDMTableID
					*/
					
					/*** Get the From and Where Clause ***/
					SET @varLogMsg = 'Get the From and Where Clause'
					
					IF EXISTS (SELECT	mapJobsID
								FROM	mapDMTableClause
								WHERE	mapJobsID		= @intJobID
									AND	mapDMTableID	= @intDMTableID)
						SET	@intDMTableClauseJobID = @intJobID
					ELSE	
						SET	@intDMTableClauseJobID = -2
					
					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						

					SET @varLogMsg = 'Get the From and Where clause IDs'
					
					SELECT	@intFromClause	= mapDMFromClauseID,
							@intWhereClause	= mapDMWhereClauseID
					FROM	mapDMTableClause
					WHERE	mapJobsID		= @intDMTableClauseJobID
						AND	mapDMTableID	= @intDMTableID

					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
						
					SET @varLogMsg = 'Get the From clause'
					
					SELECT	@varFrom		= FromWhereClause
					FROM	mapDMClause
					WHERE	mapDMClauseID	= @intFromClause
					
					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
					
					SET @varLogMsg = 'Get the Where clause'
					
					SELECT	@varWhere		= FromWhereClause
					FROM	mapDMClause
					WHERE	mapDMClauseID	= @intWhereClause
					
					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
						
					/** Do the find / replace for the FROM And WHERE Clauses **/
					SET @varLogMsg = 'Perform Replace on From and Where clauses'
					
					SET @varWhere = REPLACE(@varWhere, '@varWhereClause1', @varWhereClause1)
					SET @varWhere = REPLACE(@varWhere, '@varWhereClause2', @varWhereClause2)
					SET @varFrom = REPLACE(@varFrom, '@varFromClause1', @varFromClause1)
					SET @varFrom = REPLACE(@varFrom, '@varFromClause2', @varFromClause2)

    				IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
						
    				SET @varLogMsg = 'Set the Insert string'
					
					SET	@varInsert = SUBSTRING(@varInsert,1,LEN(@varInsert) - 5) + CHAR(13) + CHAR(10)
    				SET	@varInsert = 'INSERT INTO ' + @varTableName + CHAR(13) + CHAR(10) + CHAR(9) + ' (' + @varInsert + ')'
	    			
    				IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
	    			
    				SET @varLogMsg = 'Set the Select string'
					
					SET @varSelect = SUBSTRING(@varSelect,1,LEN(@varSelect) - 5) + CHAR(13) + CHAR(10)
    				SET @varSelect = '(SELECT DISTINCT ' + CHAR(13) + CHAR(10) + CHAR(9)	+ @varSelect
	    			
    				IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
				
					
				/*************************************************************
					QC #205948 - call to generate results from @varSQL with
						     configured records in 
				*************************************************************/		

				-- Return DynamicMapping_Generic if Defined in mapDMRegistry
				-- and replace tokens in @varSQL

				EXEC sp_mapGetDBRegValue @intClientID,                                                           
				       @intJobID,                                                           
				       'DynamicMappingRegistry',                                                          
				       @vcRegValue OUTPUT                                                          

				  IF(ISNULL(@vcRegValue,0) = 1)
				  BEGIN

				    SET @varLogMsg = 'Execute DM Registry on SQL'



			            IF (@intPrintSQLOnly = 1)
				    BEGIN
				        print '---Select BEFORE DMR Replacements--------'
					Print @varSelect
					Print @varFrom
					Print @varWhere
					EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varSelect OUTPUT, 1
                                        EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varFrom OUTPUT
                                        EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varWhere OUTPUT					
					print '---Select AFTER DMR Replacements--------'
					
					Print @varSelect
					Print @varFrom
					Print @varWhere
				    END 
                                    ELSE
                                    BEGIN
                                    
                                      EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varSelect OUTPUT
                                      EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varFrom OUTPUT
                                      EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varWhere OUTPUT
                                      
                                    END



	

				  IF @@ERROR != 0 
				  BEGIN
				    SET @intError = 1
				    GOTO ERRORHANDLER
				  END   

				END



				/*************************************************************
					END QC #205948
				*************************************************************/	
						
    				/******************************
    					Set the Whole Statement
    				*******************************/
    				SET @varLogMsg = 'Combine Insert, Select, From, and Where strings for final SQL statement'
					
				SET	@varSql = @varInsert + ' ' + @varSelect + ' ' + @varFrom + ' ' + @varWhere + ')'    			
    				SET	@varSql = @varInsert + @varSelect + @varFrom + CHAR(13) + CHAR(10) + @varWhere + ')'
    				SET	@varSQL = REPLACE(@varSQL, '@intClientID', @intClientID)
    				SET	@varSQL = REPLACE(@varSQL, '@intJobID', @intJobID)
    				SET	@varSQL = REPLACE(@varSQL, '@intSystemID', @intSystemID)
    				SET	@varSQL = REPLACE(@varSQL, '@intJobRunLogID', @intJobRunLogID)
    				
				/***************************
					QC #188782
				*****************************/
				DECLARE @dteRunDate as datetime
				DECLARE @varDte as varchar(25)
				
        			-- Return Job Run Date if Defined in mapJobsRegistry
        			EXEC sp_mapGetDBRegValue @intClientID,                                                           
				       @intJobID,                                                           
				       'JobRunDate',                                                          
				       @vcRegValue OUTPUT                                                          
				                                                                 
				IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
				BEGIN                                      
				  SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
				END                                                          
				ELSE                                                    
				BEGIN                                                          
				  SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                                
				END    
				
				-- Convert date to mm/dd/yyyy 
 				SELECT @varDte = CONVERT(varchar,@dteRunDate,101)
 				
				-- Replace SQL token @dteJobRunDate in Dynamic Mapping
				SET @varSQL = REPLACE(@varSQL, '@dteJobRunDate', '''' + @varDte + '''')
				                                                          
				/***************************
					END QC #188782
				*****************************/				
        			
				/***************************
					QC #201803
				*****************************/
				DECLARE @varPolicyNumber as varchar(25)
				
        			-- Return Job Run Date if Defined in mapJobsRegistry
        			EXEC sp_mapGetDBRegValue @intClientID,                                                           
				       @intJobID,                                                           
				       'esoPolicyNumber',                                                          
				       @vcRegValue OUTPUT                                                          
				                                                                 
	                        SET @varPolicyNumber = ISNULL(@vcRegValue,'')


 				
				-- Replace SQL token @dteJobRunDate in Dynamic Mapping
				SET @varSQL = REPLACE(@varSQL, '@varPolicyNumber', '''' + @varPolicyNumber + '''')
				                                                          
				/***************************
					END QC #201803
				*****************************/		
				
				
				/***************************
					QC ##204525
				*****************************/
				DECLARE @varPlanYear as varchar(25)
				
        			-- Return Plan Year if Defined in mapJobsRegistry
        			EXEC sp_mapGetDBRegValue @intClientID,                                                           
				   @intJobID,                                                           
				       'PlanYear',                                                          
				       @vcRegValue OUTPUT                                                          
				                                                                 
	                SET @varPlanYear = ISNULL(@vcRegValue,'')


 				
				-- Replace SQL token @dteJobRunDate in Dynamic Mapping
				SET @varSQL = REPLACE(@varSQL, '@varPlanYear', '''' + @varPlanYear + '''')
				
				
				DECLARE @varGeneric as varchar(25)
				
        			-- Return DynamicMapping_Generic if Defined in mapJobsRegistry
        			EXEC sp_mapGetDBRegValue @intClientID,                                                           
				       @intJobID,                                                           
				       'DynamicMapping_Generic',                                                          
				       @vcRegValue OUTPUT                                                          
				                                                                 
	                SET @varGeneric = ISNULL(@vcRegValue,'')


 				
				-- Replace SQL token @dteJobRunDate in Dynamic Mapping
				SET @varSQL = REPLACE(@varSQL, '@varGeneric', '''' + @varGeneric + '''')				
				                                                          
				/***************************
					END QC #204525
				*****************************/		
				
				

				
    				IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
						
						
    				-- Set @intpbEmployerID = Override if specified, otherwise mapClientID
    				/*
    				SET @varLogMsg = 'Set @intpbEmployerID = Override if specified, otherwise mapClientID'
					
					IF(@varEmployerOverride != '')
    					BEGIN
    						SET	@varSQL = REPLACE(@varSQL, '@intpbEmployerID', @varEmployerOverride)
    					END
    				ELSE
    					BEGIN
    						SET	@varSQL = REPLACE(@varSQL, '@intpbEmployerID', @intClientID)
    					END
	    			
    				IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END
					*/
	    			
					SET @varLogMsg = 'Execute final SQL statement'
					
					IF (@intPrintSQLOnly = 1)
        				BEGIN
							Print @varSQL
						END
					ELSE
        				BEGIN
    						EXEC (@varSQL)
						END 
					
					IF @@ERROR != 0 
						BEGIN
							SET @intError = 1
							GOTO ERRORHANDLER
						END   		
	    		
    			END

		END






		FETCH NEXT FROM csrDM INTO @intDMTableID
	    
	END
	
CLOSE csrDM
DEALLOCATE csrDM	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	

RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
