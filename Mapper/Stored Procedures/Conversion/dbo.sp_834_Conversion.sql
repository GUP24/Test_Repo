SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Conversion    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_834_Conversion]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_834_Conversion]
GO


CREATE procedure [dbo].[sp_834_Conversion]
						(	
						@intJobsID int
						)
				  	
/******************************************************************
Purpose :   	This will process the following conversions on the Data
			1.  Insert Constants
			2.  Convert 1 value to another
			3.  Convert 1 value to another based on other criteria
		
Inputs  :   	EmployersID
			JobID
			The table to execute the changes on
		
Returns :   	None

History	:	Thuy Bui		06/21/2004	Modified
		Added FAST_FORWARD to cursor creation

		Nathan Johnson		07/04/2004	Modified
		Changed so that overrides only match on "CodeValue" when OverrideDefault='1'
		and MethodType='2' (previously also matched on "AdditionalClause").
*******************************************************************/

AS

DECLARE @ColumnName 		varchar(255)
DECLARE	@CodeValue 			varchar(255)
DECLARE	@DecodeValue 		varchar(255)
DECLARE	@AdditionalClause 	varchar(500)
DECLARE @SQLStr				varchar(8000)
DECLARE @CurColumn			varchar(255)
DECLARE @intFlag			int

DECLARE	@intSegmentID		int
DECLARE	@varTableName		varchar(500)

/*** Build the Temp Table ***/
CREATE TABLE #tmp834Conv
	(
	[map834ConversionID] [int] ,
	[mapJobsID] [int],
	[mapSegmentID] [int],
	[OverrideDefault] [tinyint],
	[TableName] [varchar] (50),
	[ColumnName] [varchar] (50),
	[MethodType] [int],
	[CodeValue] [varchar] (50),
	[DecodeValue] [varchar] (50),
	[AdditionalClause] [varchar] (2000),
	)


DECLARE	main_cursor CURSOR FAST_FORWARD FOR
SELECT	DISTINCT 
		mapSegmentID,
		TableName
FROM	map834Conversion
WHERE	mapJobsID IN (-1,@intJobsID)

OPEN	main_cursor

FETCH NEXT FROM main_cursor INTO @intSegmentID, @varTableName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		/*** Fill the Temp Table with the Default for this segment ***/
		DELETE	
		FROM	#tmp834Conv

		INSERT 	INTO #tmp834Conv
		SELECT	*
		FROM 	map834Conversion
		WHERE	TableName		=	@varTableName
		AND 	mapJobsID		= 	-1
		AND		mapSegmentID	= 	@intSegmentID
		

		/*** Delete the Items in the Segment that match all where OD = 1 ***/
		DELETE	T
		FROM	#tmp834Conv T
				INNER JOIN map834Conversion C
					ON T.mapSegmentID = C.mapSegmentID
					AND	T.TableName = C.TableName
					AND	T.ColumnName = C.ColumnName
					AND	ISNULL(T.CodeValue,'') = ISNULL(C.CodeValue,'')
--					AND	ISNULL(T.AdditionalClause,'') = ISNULL(C.AdditionalClause,'')
		WHERE	T.mapJobsID = -1
		AND		C.mapJobsID = @intJobsID
		AND		C.OverrideDefault = 1
		

		/*** Delete the Items in the Segment that match TableColumn where OD = 2 ***/
		DELETE	T
		FROM	#tmp834Conv T
				INNER JOIN map834Conversion C
					ON T.mapSegmentID = C.mapSegmentID
					AND	T.TableName = C.TableName
					AND	T.ColumnName = C.ColumnName
		WHERE	T.mapJobsID = -1
		AND		C.mapJobsID = @intJobsID
		AND		C.OverrideDefault = 2
		

		/*** Insert the Job Specific Values into Tmp Table ***/
		INSERT INTO #tmp834Conv
		SELECT	*
		FROM 	map834Conversion
		WHERE	TableName		=	@varTableName
		AND 	mapJobsID		= 	@intJobsID
		AND		mapSegmentID	= 	@intSegmentID
		

		/*********************************************
			Table #tmp834Conv Built
		*********************************************/
		DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR 	--Constants update

		SELECT 	ltrim(rtrim(ColumnName)),
				ltrim(rtrim(CodeValue)),
				ltrim(rtrim(DecodeValue))
		FROM 	#tmp834Conv
		WHERE	TableName		=	@varTableName
		AND 	MethodType		=	0		
		AND 	mapJobsID		IN (-1,@intJobsID)
		AND		mapSegmentID	= 	@intSegmentID


		DECLARE business_rule_cursor2 CURSOR FAST_FORWARD FOR 	--Code value update

		SELECT 	ltrim(rtrim(ColumnName)),
				ltrim(rtrim(CodeValue)),
				ltrim(rtrim(DecodeValue))
		FROM 	#tmp834Conv
		WHERE 	TableName		=	@varTableName
		AND		MethodType		=	1
		AND 	mapJobsID		IN (-1,@intJobsID)
		AND		mapSegmentID	= 	@intSegmentID
		ORDER BY 	ColumnName


		DECLARE business_rule_cursor3 CURSOR FAST_FORWARD FOR 	--Additional Clause update

		SELECT 	ltrim(rtrim(ColumnName)),
				ltrim(rtrim(CodeValue)),
				ltrim(rtrim(DecodeValue)),
				ltrim(rtrim(AdditionalClause))
		FROM 	#tmp834Conv
		WHERE 	TableName		=	@varTableName
		AND		MethodType		=	2		
		AND 	mapJobsID		IN (-1,@intJobsID)
		AND		mapSegmentID	= 	@intSegmentID

		SET NOCOUNT ON

		OPEN business_rule_cursor1
			FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

			SELECT @SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
			SET @intFlag = 0

			WHILE @@FETCH_STATUS = 0
			BEGIN 
				SET @intFlag = 1

				SELECT @SQLStr = @SQLStr + '[' + @ColumnName + '] = '''  + ISNULL(@DecodeValue,'') + ''''

				FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

				IF @@FETCH_STATUS = 0 
					BEGIN
						SELECT @SQLStr = @SQLStr + " , "
					END
			END


			IF @intFlag = 1
			BEGIN
				SET @SQLStr = @SQLStr + ' WHERE mapSegmentID = ' + CAST(@intSegmentID as varchar)
						+ ' AND mapJobsID = ' + CAST(@intJobsID as varchar)
				--print (@SQLStr)
				exec(@SQLStr)
			END

		CLOSE  business_rule_cursor1
		DEALLOCATE business_rule_cursor1

		OPEN business_rule_cursor2
			FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

			SELECT 	@SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
			SET @intFlag = 0

			WHILE @@FETCH_STATUS = 0
			BEGIN 
				SET @intFlag = 1

				SELECT 	@CurColumn = 	@ColumnName
				SELECT 	@SQLStr = @SQLStr + '[' + @ColumnName + '] = CASE [' + @ColumnName + ']' +
					' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + ''''

				FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

				WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
				BEGIN
					SELECT 	@SQLStr = @SQLStr +  ' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + '''' 
									--' WHEN ' + @CodeValue + ' THEN ' + @DecodeValue

					FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
				END

				IF @@FETCH_STATUS = 0 
					BEGIN
						SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END , '
					END
			END

			SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END'

			IF @intFlag = 1
				BEGIN
					SET @SQLStr = @SQLStr + ' WHERE mapSegmentID = ' + CAST(@intSegmentID as varchar)
							+ ' AND mapJobsID = ' + CAST(@intJobsID as varchar)
					--Print (@SQLStr)
					exec(@SQLStr)
				END

		CLOSE  business_rule_cursor2
		DEALLOCATE business_rule_cursor2

		OPEN business_rule_cursor3
			FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue, @AdditionalClause

			WHILE @@FETCH_STATUS = 0
			BEGIN 
				SELECT @SQLStr = 'UPDATE ' + @varTableName +
						 ' SET [' + @ColumnName + '] = ''' + ISNULL(@DecodeValue,'') + '''  '  + 
						 'WHERE [' + @ColumnName + '] = ''' + @CodeValue  + '''  '  + ISNULL(@AdditionalClause,'') 
				SET @SQLStr = @SQLStr + ' AND mapSegmentID = ' + CAST(@intSegmentID as varchar)
						+ ' AND mapJobsID = ' + CAST(@intJobsID as varchar)	
				--print (@SQLStr)
				exec (@SQLStr)

				FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
			END

		CLOSE  business_rule_cursor3
		DEALLOCATE business_rule_cursor3
    END

    FETCH NEXT FROM main_cursor INTO @intSegmentID, @varTableName
END

CLOSE main_cursor
DEALLOCATE main_cursor

/*** Drop the Temp Table ****/
DROP TABLE #tmp834Conv

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

